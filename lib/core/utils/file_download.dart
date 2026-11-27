import '../network/api_paths.dart';
import 'file_download_stub.dart'
    if (dart.library.js_interop) 'file_download_web.dart'
    as platform;

/// Downloads a file by letting the browser fetch [apiPath] (guidelines 17.2).
/// Only relative `/api/` paths from `ApiPaths` are accepted. Throws an
/// `ArgumentError` for anything else, so a link can never point to another
/// site.
void downloadViaBrowser(String apiPath) {
  if (!isDownloadablePath(apiPath)) {
    throw ArgumentError.value(
      apiPath,
      'apiPath',
      'Must be a relative /api/ path',
    );
  }
  platform.clickDownloadAnchor(ApiPaths.absolute(apiPath));
}

/// True for a relative path that starts with `/api/` and has no scheme, host,
/// backslash, control character or dot segment.
bool isDownloadablePath(String path) {
  if (!path.startsWith('/api/')) return false;
  if (path.contains(r'\') || path.contains(RegExp(r'[\x00-\x20\x7f]'))) {
    return false;
  }
  final uri = Uri.tryParse(path);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return false;
  // Raw segments: browsers also treat %2e as a dot.
  final rawPath = path.split(RegExp(r'[?#]')).first;
  return !rawPath
      .split('/')
      .map((s) => s.toLowerCase().replaceAll('%2e', '.'))
      .any((s) => s == '.' || s == '..');
}
