import '../../features/auth/domain/entities/app_user.dart';
import '../auth/role.dart';
import '../auth/session_state.dart';
import 'routes.dart';
import 'safe_redirect.dart';

/// The role whose landing page [user] gets, by this priority: System Admin,
/// Students Admin, Course Director, Lecturer or TA, Student. Null when the user
/// holds none of them. Uses global and course roles.
Role? landingRoleFor(AppUser user) {
  final roles = user.allRoles;
  if (roles.contains(Role.systemAdmin)) return Role.systemAdmin;
  if (roles.contains(Role.studentsAdmin)) return Role.studentsAdmin;
  if (roles.contains(Role.courseDirector)) return Role.courseDirector;
  if (roles.contains(Role.lecturer)) return Role.lecturer;
  if (roles.contains(Role.ta)) return Role.ta;
  if (roles.contains(Role.student)) return Role.student;
  return null;
}

/// The landing page of one role.
String landingForRole(Role? role) => switch (role) {
  Role.systemAdmin => Routes.users,
  Role.studentsAdmin => Routes.enrolments,
  Role.courseDirector => Routes.director,
  Role.lecturer || Role.ta => Routes.teaching,
  Role.student => Routes.myCourses,
  null => Routes.forbidden,
};

/// The landing page of a user (guidelines section 9.2).
String landingFor(AppUser user) => landingForRole(landingRoleFor(user));

/// The `?from=` login URL for [path] (only the path is kept).
String loginWithFrom(String path) =>
    Uri(path: Routes.login, queryParameters: {'from': path}).toString();

/// The guard (APP_FLOW section 6.1). Returns a path to go to, or null to stay.
/// UX only: the server is the real enforcement.
String? roleRedirect(SessionState session, Uri uri) {
  final path = normalizePath(uri);
  switch (session) {
    case SessionUnknown() || SessionUnavailable():
      // The app shows the splash, the URL is kept.
      return null;
    case SessionSignedOut(:final keepFrom):
      if (Routes.publicPaths.contains(path)) return null;
      if (keepFrom &&
          path != Routes.home &&
          path != Routes.forbidden &&
          matchesKnownRoute(path)) {
        return loginWithFrom(path);
      }
      return Routes.login;
    case SessionSignedIn(:final user):
      if (user.mustChangePassword) {
        return path == Routes.changePassword || path == Routes.guidance
            ? null
            : Routes.changePassword;
      }
      if (path == Routes.login || path == Routes.home) {
        return safeFrom(uri.queryParameters['from'], user) ?? landingFor(user);
      }
      final needed = rolesForPath(path);
      if (needed != null && user.allRoles.intersection(needed).isEmpty) {
        return Routes.forbidden;
      }
      return null;
  }
}
