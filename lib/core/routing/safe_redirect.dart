import '../../features/auth/domain/entities/app_user.dart';
import 'routes.dart';

/// Paths a `?from=` may never point to.
const Set<String> _neverFrom = {
  Routes.home,
  Routes.login,
  Routes.changePassword,
  Routes.forbidden,
};

const int _maxFromLength = 512;

/// The `from` value of the login URL, if it is safe to follow, otherwise null
/// (APP_FLOW section 6.2). It must:
/// - start with `/`, but not `//` or `/\`;
/// - have no scheme, `@`, backslash, control character or `.`/`..` segment;
/// - match a known route (query and fragment are removed first);
/// - not be `/login`, `/`, `/403` or `/change-password`;
/// - be allowed for the roles of [user] (global and course roles).
///
/// Only the clean path is returned. The guard still runs on it afterwards.
String? safeFrom(String? raw, AppUser user) {
  if (raw == null || raw.isEmpty || raw.length > _maxFromLength) return null;
  if (!raw.startsWith('/') || raw.startsWith('//')) return null;
  for (final unit in raw.codeUnits) {
    // Control characters (and DEL), backslash, and @.
    if (unit < 0x20 || unit == 0x7f || unit == 0x5c || unit == 0x40) {
      return null;
    }
  }
  final Uri uri;
  try {
    uri = Uri.parse(raw);
  } on FormatException {
    return null;
  }
  if (uri.hasScheme || uri.hasAuthority) return null;
  final path = normalizePath(uri);
  if (!path.startsWith('/') || path.startsWith('//')) return null;
  final segments = path.split('/');
  if (segments.any((s) => s == '.' || s == '..')) return null;
  if (!matchesKnownRoute(path) || _neverFrom.contains(path)) return null;
  final needed = rolesForPath(path);
  if (needed != null && user.allRoles.intersection(needed).isEmpty) {
    return null;
  }
  return path;
}
