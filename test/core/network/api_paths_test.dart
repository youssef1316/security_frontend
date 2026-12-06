import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_paths.dart';

void main() {
  group('encoding', () {
    test('slash, question mark, hash, space and percent are encoded', () {
      const id = 'a/b?c#d e%f';
      final path = ApiPaths.adminUser(id);
      expect(path, '/api/admin/users/a%2Fb%3Fc%23d%20e%25f');
      final uri = Uri.parse(path);
      expect(uri.pathSegments.last, id);
      expect(uri.hasQuery, isFalse);
      expect(uri.hasFragment, isFalse);
    });

    test('a path traversal id stays one segment', () {
      final path = ApiPaths.material('off', '../secret');
      expect(path, '/api/offerings/off/materials/..%2Fsecret');
      expect(Uri.parse(path).pathSegments, [
        'api',
        'offerings',
        'off',
        'materials',
        '../secret',
      ]);
    });

    test('a dot-segment id is refused', () {
      expect(() => ApiPaths.adminUser('..'), throwsArgumentError);
      expect(() => ApiPaths.adminUser('.'), throwsArgumentError);
      expect(() => ApiPaths.adminUser(''), throwsArgumentError);
    });

    test('every id of every builder is encoded', () {
      const bad = 'x/../y?z';
      const enc = 'x%2F..%2Fy%3Fz';
      final paths = <String>[
        ApiPaths.mySession(bad),
        ApiPaths.adminUser(bad),
        ApiPaths.adminUserRoles(bad),
        ApiPaths.adminUserRole(bad, bad),
        ApiPaths.adminUserTemporaryPassword(bad),
        ApiPaths.adminUserSessionsRevoke(bad),
        ApiPaths.courseOfferings(bad),
        ApiPaths.offeringStaff(bad),
        ApiPaths.gradebook(bad),
        ApiPaths.directorOfferingAssignments(bad),
        ApiPaths.offeringStaffMember(bad, bad, bad),
        ApiPaths.studentsAdminEnrolments(bad),
        ApiPaths.studentsAdminEnrolment(bad),
        ApiPaths.studentSubmissionDownload(bad),
        ApiPaths.globalAnnouncement(bad),
        ApiPaths.offeringAnnouncements(bad),
        ApiPaths.offeringAnnouncement(bad, bad),
        ApiPaths.materials(bad),
        ApiPaths.material(bad, bad),
        ApiPaths.materialDownload(bad, bad),
        ApiPaths.assignments(bad),
        ApiPaths.assignment(bad, bad),
        ApiPaths.assignmentSubmissions(bad, bad),
        ApiPaths.submissionDownload(bad, bad),
        ApiPaths.grade(bad, bad),
        ApiPaths.materialVisibility(bad, bad),
        ApiPaths.directorOfferingPassingGrade(bad),
        ApiPaths.publishAllGrades(bad, bad),
      ];
      for (final p in paths) {
        expect(p, contains(enc), reason: p);
        expect(p, isNot(contains('..%2F..')), reason: p);
        expect(p.contains('/../'), isFalse, reason: p);
        expect(p.contains('?'), isFalse, reason: p);
        expect(p.contains('#'), isFalse, reason: p);
        expect(p, startsWith('/api/'));
      }
    });
  });

  group('query strings', () {
    test('null and empty values are dropped', () {
      expect(ApiPaths.adminUsers(), '/api/admin/users');
      expect(ApiPaths.adminUsers(q: '', page: null), '/api/admin/users');
      expect(
        ApiPaths.adminUsers(q: 'ann lee', page: 2, pageSize: 25),
        '/api/admin/users?q=ann+lee&page=2&pageSize=25',
      );
      expect(
        ApiPaths.staffDirectory(role: 'TA', q: null, page: 1),
        '/api/staff-directory?role=TA&page=1',
      );
    });

    test('values are encoded', () {
      final path = ApiPaths.studentsAdminStudents(q: 'a&b=c#d');
      final uri = Uri.parse(path);
      expect(uri.queryParameters, {'q': 'a&b=c#d'});
      expect(uri.hasFragment, isFalse);
    });

    test('report dates are sent as UTC ISO 8601', () {
      final path = ApiPaths.incidents(
        from: DateTime.utc(2026, 1, 1),
        to: DateTime.utc(2026, 1, 31, 12),
        type: 'lockout',
        page: 1,
        pageSize: 50,
      );
      final uri = Uri.parse(path);
      expect(uri.path, '/api/admin/security/incidents');
      expect(uri.queryParameters['from'], '2026-01-01T00:00:00.000Z');
      expect(uri.queryParameters['to'], '2026-01-31T12:00:00.000Z');
      expect(uri.queryParameters['type'], 'lockout');
      expect(uri.queryParameters.containsKey('ip'), isFalse);
    });

    test('a local time is converted to UTC', () {
      final local = DateTime(2026, 6, 1, 12);
      final path = ApiPaths.accessReport(from: local);
      expect(
        Uri.parse(path).queryParameters['from'],
        local.toUtc().toIso8601String(),
      );
    });
  });

  group('routes match endpoints.md', () {
    test('spot checks', () {
      expect(ApiPaths.csrf, '/api/auth/csrf');
      expect(ApiPaths.login, '/api/auth/login');
      expect(ApiPaths.logout, '/api/auth/logout');
      expect(ApiPaths.me, '/api/me');
      expect(ApiPaths.changePassword, '/api/me/password');
      expect(ApiPaths.mySessions, '/api/me/sessions');
      expect(ApiPaths.mySession('s1'), '/api/me/sessions/s1');
      expect(
        ApiPaths.adminUserRole('u1', 'CourseDirector'),
        '/api/admin/users/u1/roles/CourseDirector',
      );
      expect(
        ApiPaths.adminUserTemporaryPassword('u1'),
        '/api/admin/users/u1/temporary-password',
      );
      expect(
        ApiPaths.adminUserSessionsRevoke('u1'),
        '/api/admin/users/u1/sessions/revoke',
      );
      expect(
        ApiPaths.loginAttempts(outcome: 'failure'),
        '/api/admin/security/login-attempts?outcome=failure',
      );
      expect(ApiPaths.auditLogs(), '/api/admin/security/audit-logs');
      expect(ApiPaths.accessReport(), '/api/admin/reports/access');
      expect(ApiPaths.accessReportCsv(), '/api/admin/reports/access.csv');
      expect(ApiPaths.courses, '/api/courses');
      expect(ApiPaths.courseOfferings('c1'), '/api/courses/c1/offerings');
      expect(
        ApiPaths.directorOfferings(page: 1),
        '/api/director/offerings?page=1',
      );
      expect(
        ApiPaths.directorOfferingAssignments('o 1', page: 2, pageSize: 100),
        '/api/director/offerings/o%201/assignments?page=2&pageSize=100',
      );
      expect(ApiPaths.offeringStaff('o1'), '/api/offerings/o1/staff');
      expect(ApiPaths.gradebook('o1'), '/api/offerings/o1/gradebook');
      expect(
        ApiPaths.gradebook('o 1', page: 2, pageSize: 25),
        '/api/offerings/o%201/gradebook?page=2&pageSize=25',
      );
      expect(
        ApiPaths.offeringStaffMember('o1', 'u1', 'TA'),
        '/api/offerings/o1/staff/u1/TA',
      );
      expect(ApiPaths.departments, '/api/departments');
      expect(
        ApiPaths.studentsAdminOfferings(),
        '/api/students-admin/offerings',
      );
      expect(
        ApiPaths.studentsAdminEnrolments('o1', status: 'active'),
        '/api/students-admin/offerings/o1/enrolments?status=active',
      );
      expect(
        ApiPaths.studentsAdminEnrolment('e1'),
        '/api/students-admin/enrolments/e1',
      );
      expect(ApiPaths.studentOfferings(), '/api/student/offerings');
      expect(ApiPaths.studentSubmissions(), '/api/student/submissions');
      expect(
        ApiPaths.studentSubmissionDownload('s1'),
        '/api/student/submissions/s1/download',
      );
      expect(ApiPaths.studentGrades(), '/api/student/grades');
      expect(ApiPaths.staffOfferings(), '/api/staff/offerings');
      expect(ApiPaths.globalAnnouncements(), '/api/announcements/global');
      expect(ApiPaths.globalAnnouncement('a1'), '/api/announcements/global/a1');
      expect(
        ApiPaths.offeringAnnouncement('o1', 'a1'),
        '/api/offerings/o1/announcements/a1',
      );
      expect(
        ApiPaths.materialDownload('o1', 'm1'),
        '/api/offerings/o1/materials/m1/download',
      );
      expect(
        ApiPaths.assignment('o1', 'a1'),
        '/api/offerings/o1/assignments/a1',
      );
      expect(
        ApiPaths.assignmentSubmissions('o1', 'a1', page: 3),
        '/api/offerings/o1/assignments/a1/submissions?page=3',
      );
      expect(
        ApiPaths.submissionDownload('o1', 's1'),
        '/api/offerings/o1/submissions/s1/download',
      );
      expect(
        ApiPaths.grade('o1', 's1'),
        '/api/offerings/o1/submissions/s1/grade',
      );
      expect(
        ApiPaths.materialVisibility('o1', 'm1'),
        '/api/offerings/o1/materials/m1/visibility',
      );
      expect(
        ApiPaths.directorOfferingPassingGrade('o1'),
        '/api/director/offerings/o1/passing-grade',
      );
      expect(
        ApiPaths.publishAllGrades('o1', 'a1'),
        '/api/offerings/o1/assignments/a1/grades/publish',
      );
    });

    test('absolute() prepends the (empty by default) base URL', () {
      expect(ApiPaths.absolute('/api/me'), '/api/me');
    });
  });
}
