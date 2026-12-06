import '../auth/role.dart';

/// Every route of APP_FLOW section 6.3. There is no `/activate` (FD2).
abstract final class Routes {
  // Common
  static const home = '/';
  static const login = '/login';
  static const changePassword = '/change-password';
  static const account = '/account';
  static const guidance = '/security-guidance';
  static const forbidden = '/403';
  static const announcements = '/announcements';

  // Student
  static const myCourses = '/student/courses';
  static const mySubmissions = '/student/submissions';
  static const myGrades = '/student/grades';

  // Staff (TA, Lecturer)
  static const teaching = '/staff/offerings';

  // Course Director
  static const director = '/director/offerings';
  static const newCourse = '/director/courses/new';

  // Students Admin
  static const enrolments = '/students-admin/offerings';
  static const studentAccounts = '/students-admin/students/accounts';

  // System Admin
  static const users = '/admin/users';
  static const adminAnnouncements = '/admin/announcements';
  static const incidents = '/admin/security/incidents';
  static const loginAttempts = '/admin/security/login-attempts';
  static const auditLogs = '/admin/security/audit-logs';
  static const accessReport = '/admin/reports/access';

  // go_router patterns (the `:name` parts are path parameters)
  static const offeringWeeksPattern = '/offerings/:offeringId/weeks';
  static const offeringWeekPattern = '/offerings/:offeringId/weeks/:week';
  static const offeringMaterialsPattern = '/offerings/:offeringId/materials';
  static const offeringAssignmentsPattern =
      '/offerings/:offeringId/assignments';
  static const offeringAnnouncementsPattern =
      '/offerings/:offeringId/announcements';
  static const assignmentPattern =
      '/offerings/:offeringId/assignments/:assignmentId';
  static const assignmentSubmissionsPattern =
      '/offerings/:offeringId/assignments/:assignmentId/submissions';
  static const offeringGradebookPattern = '/offerings/:offeringId/gradebook';
  static const offeringStaffPattern = '/director/offerings/:offeringId/staff';
  static const directorAssignmentsPattern =
      '/director/offerings/:offeringId/assignments';
  static const newOfferingPattern = '/director/courses/:courseId/offerings/new';
  static const offeringEnrolmentsPattern =
      '/students-admin/offerings/:offeringId/enrolments';
  static const userPattern = '/admin/users/:id';
  static const studentAccountPattern = '/students-admin/students/accounts/:id';

  /// The path value of the "General" section (content that has no week).
  static const generalWeek = 'general';

  // Builders. Every id is encoded as one path segment.
  static String offeringWeeks(String offeringId) =>
      '/offerings/${_segment(offeringId)}/weeks';

  /// One week page: [week] 1 to the week count, or null for "General".
  static String offeringWeek(String offeringId, int? week) =>
      '${offeringWeeks(offeringId)}/${week == null ? generalWeek : '$week'}';

  /// Reads the `:week` path value: a week number, null for "General", or
  /// throws `FormatException` for anything else.
  static int? parseWeek(String value) {
    if (value == generalWeek) return null;
    final week = int.tryParse(value);
    if (week == null || week < 1 || '$week' != value) {
      throw FormatException('Not a week', value);
    }
    return week;
  }

  static String offeringAssignments(String offeringId) =>
      '/offerings/${_segment(offeringId)}/assignments';
  static String offeringAnnouncements(String offeringId) =>
      '/offerings/${_segment(offeringId)}/announcements';
  static String assignment(String offeringId, String assignmentId) =>
      '${offeringAssignments(offeringId)}/${_segment(assignmentId)}';
  static String assignmentSubmissions(String offeringId, String assignmentId) =>
      '${assignment(offeringId, assignmentId)}/submissions';
  static String offeringGradebook(String offeringId) =>
      '/offerings/${_segment(offeringId)}/gradebook';
  static String offeringStaff(String offeringId) =>
      '/director/offerings/${_segment(offeringId)}/staff';
  static String directorAssignments(String offeringId) =>
      '/director/offerings/${_segment(offeringId)}/assignments';
  static String newOffering(String courseId) =>
      '/director/courses/${_segment(courseId)}/offerings/new';
  static String offeringEnrolments(String offeringId) =>
      '/students-admin/offerings/${_segment(offeringId)}/enrolments';
  static String user(String id) => '/admin/users/${_segment(id)}';
  static String studentAccount(String id) =>
      '/students-admin/students/accounts/${_segment(id)}';

  /// Every route pattern of the app. A path is "known" when it matches one.
  static const List<String> patterns = [
    home,
    login,
    changePassword,
    account,
    guidance,
    forbidden,
    announcements,
    myCourses,
    mySubmissions,
    myGrades,
    teaching,
    director,
    newCourse,
    enrolments,
    studentAccounts,
    users,
    adminAnnouncements,
    incidents,
    loginAttempts,
    auditLogs,
    accessReport,
    offeringWeeksPattern,
    offeringWeekPattern,
    offeringMaterialsPattern,
    offeringAssignmentsPattern,
    offeringAnnouncementsPattern,
    offeringGradebookPattern,
    assignmentPattern,
    assignmentSubmissionsPattern,
    offeringStaffPattern,
    directorAssignmentsPattern,
    newOfferingPattern,
    offeringEnrolmentsPattern,
    userPattern,
    studentAccountPattern,
  ];

  /// Routes that need no session.
  static const Set<String> publicPaths = {login, guidance};

  /// One path segment: encoded, and never empty, `.` or `..`.
  static String _segment(String id) {
    if (id.isEmpty || id == '.' || id == '..') {
      throw ArgumentError.value(id, 'id', 'Not a valid id');
    }
    return Uri.encodeComponent(id);
  }
}

/// The guard prefix table (APP_FLOW section 6.4). The key is the FIRST path
/// segment, so only whole segments match: `students-admin` is not `student`,
/// `administrator` is not `admin`. A path whose first segment is not here has
/// no role rule.
const Map<String, Set<Role>> routePrefixRoles = {
  'student': {Role.student},
  'staff': {Role.ta, Role.lecturer},
  'director': {Role.courseDirector},
  'students-admin': {Role.studentsAdmin},
  'admin': {Role.systemAdmin},
  'offerings': {Role.student, Role.ta, Role.lecturer, Role.courseDirector},
};

/// The path without query, fragment and a trailing slash. `/` stays `/`.
String normalizePath(Uri uri) {
  var path = uri.path;
  while (path.length > 1 && path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return path.isEmpty ? '/' : path;
}

/// The roles a path needs, or null when the path has no role rule (it is
/// open to every signed-in user, or it is not a route at all).
Set<Role>? rolesForPath(String path) {
  final first = path.split('/').where((s) => s.isNotEmpty).firstOrNull;
  if (first == null) return null;
  String name;
  try {
    name = Uri.decodeComponent(first);
  } on FormatException {
    name = first;
  }
  return routePrefixRoles[name.toLowerCase()];
}

/// Whether [path] matches one of [Routes.patterns]: same number of segments,
/// each equal, or a non-empty value where the pattern has `:name`.
bool matchesKnownRoute(String path) {
  if (!path.startsWith('/')) return false;
  final segments = path == '/' ? <String>[] : path.substring(1).split('/');
  for (final pattern in Routes.patterns) {
    final parts = pattern == '/' ? <String>[] : pattern.substring(1).split('/');
    if (parts.length != segments.length) continue;
    var ok = true;
    for (var i = 0; i < parts.length; i++) {
      final part = parts[i];
      if (part.startsWith(':')) {
        if (segments[i].isEmpty) {
          ok = false;
          break;
        }
      } else if (part != segments[i]) {
        ok = false;
        break;
      }
    }
    if (ok) return true;
  }
  return false;
}
