// Dev-only static server for `build/web` that sends the backend's exact CSP.
//
// Usage:
//   1. flutter build web --profile --csp --no-web-resources-cdn \
//        --dart-define=API_BASE_URL=http://localhost:5080
//   2. dart run tool/serve_csp.dart
//   3. Open http://localhost:5173 and watch the browser console for CSP
//      violations.
//
// Why a profile build: the FD1 guard in main() refuses to start a release
// build that has API_BASE_URL set, and this test needs the define (the API
// runs on :5080, a different origin).
//
// Port 5173 is used because the backend's dev CORS allows only that origin.
// The server binds to loopback only. It is NOT for production: the real
// build is served by the backend with the same headers (backend item 18).
//
// dart:io only, no packages.
import 'dart:io';

/// The backend CSP (FRONTEND_GUIDELINES section 16), with one test-only
/// addition: `connect-src` also allows the dev API origin, because this
/// server is on :5173 and the API is on :5080.
const String contentSecurityPolicy =
    "default-src 'self'; "
    "script-src 'self' 'wasm-unsafe-eval'; "
    "style-src 'self' 'unsafe-inline'; "
    "img-src 'self' data: blob:; "
    "font-src 'self'; "
    // Test-only addition (not in the backend CSP): the dev API origin.
    "connect-src 'self' http://localhost:5080; "
    "object-src 'none'; "
    "base-uri 'self'; "
    "frame-ancestors 'none'; "
    "form-action 'self'";

const Map<String, String> securityHeaders = {
  'Content-Security-Policy': contentSecurityPolicy,
  'X-Content-Type-Options': 'nosniff',
  'X-Frame-Options': 'DENY',
  'Referrer-Policy': 'no-referrer',
  'Cache-Control': 'no-store',
};

const Map<String, String> _contentTypes = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.wasm': 'application/wasm',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff2': 'font/woff2',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.txt': 'text/plain; charset=utf-8',
};

String contentTypeFor(String path) {
  final dot = path.lastIndexOf('.');
  if (dot < 0) return 'application/octet-stream';
  return _contentTypes[path.substring(dot).toLowerCase()] ??
      'application/octet-stream';
}

/// Turns a raw request path into safe path segments below the web root.
///
/// Returns null (refuse) for: a backslash, `..` segments (also when encoded,
/// for example `%2e%2e`), an absolute or drive-style path, a NUL byte, or an
/// encoded slash. An empty list means the root.
List<String>? safeSegments(String rawPath) {
  if (rawPath.isEmpty || !rawPath.startsWith('/')) return null;
  // Decode once. A double-encoded value stays a literal `%` and is just a
  // file name that does not exist.
  final String decoded;
  try {
    decoded = Uri.decodeComponent(rawPath);
  } on ArgumentError {
    return null;
  }
  if (decoded.contains('\\') || decoded.contains('\u0000')) return null;
  if (rawPath.toLowerCase().contains('%2f') ||
      rawPath.toLowerCase().contains('%5c')) {
    return null;
  }
  // `//etc/passwd` style: an empty first segment means an absolute path.
  final raw = decoded.substring(1).split('/');
  final segments = <String>[];
  for (var i = 0; i < raw.length; i++) {
    final s = raw[i];
    if (s == '..' || s == '.') return null;
    if (s.isEmpty) {
      // Only a trailing slash is fine.
      if (i == raw.length - 1) continue;
      return null;
    }
    // Windows drive letters such as `C:`.
    if (s.contains(':')) return null;
    segments.add(s);
  }
  return segments;
}

/// Resolves a request path to a file path below [root]. Falls back to
/// `index.html` for unknown paths without a file extension (SPA routes).
/// Returns null when the request must be refused or the file is missing.
String? resolveFile(String root, String rawPath) {
  final segments = safeSegments(rawPath);
  if (segments == null) return null;
  final base = Directory(root).absolute.path;
  if (segments.isEmpty) return '$base/index.html';
  final candidate = '$base/${segments.join('/')}';
  final type = FileSystemEntity.typeSync(candidate, followLinks: false);
  if (type == FileSystemEntityType.file) return candidate;
  if (type == FileSystemEntityType.directory) return '$base/index.html';
  final hasExtension = segments.last.contains('.');
  return hasExtension ? null : '$base/index.html';
}

Future<void> _handle(HttpRequest request, String root) async {
  final response = request.response;
  securityHeaders.forEach(response.headers.set);
  if (request.method != 'GET' && request.method != 'HEAD') {
    response.statusCode = HttpStatus.methodNotAllowed;
    await response.close();
    return;
  }
  // request.uri.path keeps the raw (still percent-encoded) path, so the
  // checks in safeSegments see `%2e%2e` as sent by the client.
  final isRefused = safeSegments(request.uri.path) == null;
  final file = isRefused ? null : resolveFile(root, request.uri.path);
  if (file == null) {
    response.statusCode = isRefused
        ? HttpStatus.badRequest
        : HttpStatus.notFound;
    response.headers.contentType = ContentType.text;
    response.write(isRefused ? 'Bad request' : 'Not found');
    await response.close();
    return;
  }
  response.headers.set('Content-Type', contentTypeFor(file));
  if (request.method == 'HEAD') {
    await response.close();
    return;
  }
  await response.addStream(File(file).openRead());
  await response.close();
}

Future<void> main(List<String> args) async {
  const root = 'build/web';
  if (!Directory(root).existsSync()) {
    stderr.writeln('build/web not found. Build first (see the header).');
    exitCode = 1;
    return;
  }
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 5173);
  stdout.writeln('Serving $root on http://localhost:5173 with the CSP header.');
  stdout.writeln('Test-only: connect-src also allows http://localhost:5080.');
  await for (final request in server) {
    try {
      await _handle(request, root);
    } on Object {
      // Never print request data. Close the connection quietly.
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } on Object {
        // ignore
      }
    }
  }
}
