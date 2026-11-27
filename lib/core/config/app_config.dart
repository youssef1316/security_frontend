/// Non-secret client settings (guidelines section 15). Everything here is
/// public: it ships inside the build.
abstract final class AppConfig {
  /// Dev only (FD1): `--dart-define=API_BASE_URL=http://localhost:5080`.
  /// Empty means same origin with relative `/api/...` paths (release).
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Upload size limit, for early feedback only. The server enforces it.
  static const int maxUploadBytes = 26214400;

  /// Upload allow-list, for early feedback only. The server enforces it.
  static const Set<String> allowedExtensions = {
    '.pdf',
    '.docx',
    '.pptx',
    '.xlsx',
    '.zip',
    '.txt',
    '.png',
    '.jpg',
  };

  static const Duration idleWarning = Duration(minutes: 25);
  static const Duration idleTimeout = Duration(minutes: 30);

  /// Longest date window the report routes accept.
  static const Duration reportMaxWindow = Duration(days: 90);
}

/// The FD1 start-up guard. Returns an error text when the app must not start,
/// otherwise null.
///
/// - A release build must use the same origin, so `apiBaseUrl` must be empty.
/// - A non-empty value must be `http(s)://host[:port]`: no path, query,
///   fragment or credentials.
String? configError({required bool isRelease, required String apiBaseUrl}) {
  if (apiBaseUrl.isEmpty) return null;
  if (isRelease) {
    return 'API_BASE_URL must be empty in a release build '
        '(same origin, relative /api paths).';
  }
  final uri = Uri.tryParse(apiBaseUrl);
  final valid =
      uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      uri.path.isEmpty &&
      !uri.hasQuery &&
      !uri.hasFragment &&
      !apiBaseUrl.contains(RegExp(r'\s'));
  if (!valid) {
    return 'API_BASE_URL must look like http(s)://host[:port] '
        'with no path, query or credentials.';
  }
  return null;
}
