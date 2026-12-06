import '../config/app_config.dart';

/// Every API route, in one file (guidelines section 5.2). Paths are relative
/// (`/api/...`). Every id goes through [_id]. Query values that are null or
/// empty are dropped.
abstract final class ApiPaths {
  // Auth and own account
  static const String csrf = '/api/auth/csrf';
  static const String login = '/api/auth/login';
  static const String logout = '/api/auth/logout';
  static const String me = '/api/me';
  static const String changePassword = '/api/me/password';
  static const String mySessions = '/api/me/sessions';
  static String mySession(String id) => '$mySessions/${_id(id)}';

  // System Admin: users
  static String adminUsers({String? q, int? page, int? pageSize}) =>
      _build('/api/admin/users', {'q': q, 'page': page, 'pageSize': pageSize});
  static String adminUser(String id) => '/api/admin/users/${_id(id)}';
  static String adminUserRoles(String id) => '${adminUser(id)}/roles';
  static String adminUserRole(String id, String role) =>
      '${adminUserRoles(id)}/${_id(role)}';
  static String adminUserTemporaryPassword(String id) =>
      '${adminUser(id)}/temporary-password';
  static String adminUserSessionsRevoke(String id) =>
      '${adminUser(id)}/sessions/revoke';

  // System Admin: security reports (from and to are sent as UTC ISO 8601)
  static String incidents({
    DateTime? from,
    DateTime? to,
    String? type,
    String? userId,
    String? ip,
    int? page,
    int? pageSize,
  }) => _build('/api/admin/security/incidents', {
    'from': _utc(from),
    'to': _utc(to),
    'type': type,
    'userId': userId,
    'ip': ip,
    'page': page,
    'pageSize': pageSize,
  });
  static String loginAttempts({
    DateTime? from,
    DateTime? to,
    String? email,
    String? ip,
    String? outcome,
    int? page,
    int? pageSize,
  }) => _build('/api/admin/security/login-attempts', {
    'from': _utc(from),
    'to': _utc(to),
    'email': email,
    'ip': ip,
    'outcome': outcome,
    'page': page,
    'pageSize': pageSize,
  });
  static String auditLogs({
    DateTime? from,
    DateTime? to,
    String? action,
    String? userId,
    String? entityType,
    String? ip,
    int? page,
    int? pageSize,
  }) => _build('/api/admin/security/audit-logs', {
    'from': _utc(from),
    'to': _utc(to),
    'action': action,
    'userId': userId,
    'entityType': entityType,
    'ip': ip,
    'page': page,
    'pageSize': pageSize,
  });
  static String accessReport({
    DateTime? from,
    DateTime? to,
    String? userId,
    int? page,
    int? pageSize,
  }) => _build('/api/admin/reports/access', {
    'from': _utc(from),
    'to': _utc(to),
    'userId': userId,
    'page': page,
    'pageSize': pageSize,
  });
  static String accessReportCsv({
    DateTime? from,
    DateTime? to,
    String? userId,
  }) => _build('/api/admin/reports/access.csv', {
    'from': _utc(from),
    'to': _utc(to),
    'userId': userId,
  });

  // Course Director
  static const String courses = '/api/courses';
  static String courseOfferings(String courseId) =>
      '$courses/${_id(courseId)}/offerings';
  static String directorOfferings({int? page, int? pageSize}) =>
      _paged('/api/director/offerings', page, pageSize);

  /// `PATCH` with `{passingGrade}` (the Course Director of the offering).
  static String directorOfferingPassingGrade(String offeringId) =>
      '/api/director/offerings/${_id(offeringId)}/passing-grade';

  /// D98: the Course Director's list of assignments (id, title, due date,
  /// maximum mark; no instructions). The normal assignment list is `403` for a
  /// Course Director.
  static String directorOfferingAssignments(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => _paged(
    '/api/director/offerings/${_id(offeringId)}/assignments',
    page,
    pageSize,
  );
  static String offeringStaff(String offeringId) =>
      '${_offering(offeringId)}/staff';
  static String offeringStaffMember(
    String offeringId,
    String userId,
    String role,
  ) => '${offeringStaff(offeringId)}/${_id(userId)}/${_id(role)}';
  static String staffDirectory({
    String? role,
    String? q,
    int? page,
    int? pageSize,
  }) => _build('/api/staff-directory', {
    'role': role,
    'q': q,
    'page': page,
    'pageSize': pageSize,
  });
  static const String departments = '/api/departments';

  // Students Admin
  static String studentsAdminOfferings({int? page, int? pageSize}) =>
      _paged('/api/students-admin/offerings', page, pageSize);
  static String studentsAdminStudents({String? q, int? page, int? pageSize}) =>
      _build('/api/students-admin/students', {
        'q': q,
        'page': page,
        'pageSize': pageSize,
      });

  // Students Admin: student accounts (the same five actions as the System
  // Admin users, for student accounts only)
  static String studentAccounts({String? q, int? page, int? pageSize}) =>
      _build('/api/students-admin/students/accounts', {
        'q': q,
        'page': page,
        'pageSize': pageSize,
      });
  static String studentAccount(String id) =>
      '/api/students-admin/students/accounts/${_id(id)}';
  static String studentAccountTemporaryPassword(String id) =>
      '${studentAccount(id)}/temporary-password';
  static String studentAccountSessionsRevoke(String id) =>
      '${studentAccount(id)}/sessions/revoke';

  /// GET (with an optional `status`) and POST use the same path.
  static String studentsAdminEnrolments(
    String offeringId, {
    String? status,
    int? page,
    int? pageSize,
  }) => _build('/api/students-admin/offerings/${_id(offeringId)}/enrolments', {
    'status': status,
    'page': page,
    'pageSize': pageSize,
  });
  static String studentsAdminEnrolment(String enrolmentId) =>
      '/api/students-admin/enrolments/${_id(enrolmentId)}';

  // Student
  static String studentOfferings({int? page, int? pageSize}) =>
      _paged('/api/student/offerings', page, pageSize);
  static String studentSubmissions({int? page, int? pageSize}) =>
      _paged('/api/student/submissions', page, pageSize);
  static String studentSubmissionDownload(String submissionId) =>
      '/api/student/submissions/${_id(submissionId)}/download';
  static String studentGrades({int? page, int? pageSize}) =>
      _paged('/api/student/grades', page, pageSize);

  // Staff (TA, Lecturer)
  static String staffOfferings({int? page, int? pageSize}) =>
      _paged('/api/staff/offerings', page, pageSize);

  // Announcements
  static String globalAnnouncements({int? page, int? pageSize}) =>
      _paged('/api/announcements/global', page, pageSize);
  static String globalAnnouncement(String announcementId) =>
      '/api/announcements/global/${_id(announcementId)}';
  static String offeringAnnouncements(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => _paged('${_offering(offeringId)}/announcements', page, pageSize);
  static String offeringAnnouncement(
    String offeringId,
    String announcementId,
  ) => '${_offering(offeringId)}/announcements/${_id(announcementId)}';

  // Gradebook (TA, Lecturer, Course Director): one page of students, one column
  // per assignment
  static String gradebook(String offeringId, {int? page, int? pageSize}) =>
      _paged('${_offering(offeringId)}/gradebook', page, pageSize);

  // Materials
  static String materials(String offeringId, {int? page, int? pageSize}) =>
      _paged('${_offering(offeringId)}/materials', page, pageSize);
  static String material(String offeringId, String materialId) =>
      '${_offering(offeringId)}/materials/${_id(materialId)}';
  static String materialDownload(String offeringId, String materialId) =>
      '${material(offeringId, materialId)}/download';

  /// `PATCH` with `{hidden}` (TA and Lecturer only).
  static String materialVisibility(String offeringId, String materialId) =>
      '${material(offeringId, materialId)}/visibility';

  // Assignments
  static String assignments(String offeringId, {int? page, int? pageSize}) =>
      _paged('${_offering(offeringId)}/assignments', page, pageSize);
  static String assignment(String offeringId, String assignmentId) =>
      '${_offering(offeringId)}/assignments/${_id(assignmentId)}';

  // Submissions: POST by a student, GET (paged) by staff and the Director
  static String assignmentSubmissions(
    String offeringId,
    String assignmentId, {
    int? page,
    int? pageSize,
  }) => _paged(
    '${assignment(offeringId, assignmentId)}/submissions',
    page,
    pageSize,
  );
  static String submissionDownload(String offeringId, String submissionId) =>
      '${_offering(offeringId)}/submissions/${_id(submissionId)}/download';

  // Grades: PUT (staff draft), PATCH (Director, If-Match)
  static String grade(String offeringId, String submissionId) =>
      '${_offering(offeringId)}/submissions/${_id(submissionId)}/grade';
  static String publishAllGrades(String offeringId, String assignmentId) =>
      '${assignment(offeringId, assignmentId)}/grades/publish';

  /// The full URL for a browser download (the anchor needs a host in dev).
  static String absolute(String path) => AppConfig.apiBaseUrl + path;

  static String _offering(String offeringId) =>
      '/api/offerings/${_id(offeringId)}';

  /// Encodes one path segment. `Uri.encodeComponent` leaves `.` alone, and a
  /// segment of `.` or `..` would be collapsed by the URL parser (path
  /// traversal), so those and empty ids are refused.
  static String _id(String id) {
    if (id.isEmpty || id == '.' || id == '..') {
      throw ArgumentError.value(id, 'id', 'Not a valid id');
    }
    return Uri.encodeComponent(id);
  }

  static String? _utc(DateTime? value) => value?.toUtc().toIso8601String();

  static String _paged(String path, int? page, int? pageSize) =>
      _build(path, {'page': page, 'pageSize': pageSize});

  static String _build(String path, Map<String, Object?> query) {
    final params = <String, String>{
      for (final entry in query.entries)
        if (entry.value != null && entry.value.toString().isNotEmpty)
          entry.key: entry.value.toString(),
    };
    if (params.isEmpty) return path;
    return Uri(path: path, queryParameters: params).toString();
  }
}
