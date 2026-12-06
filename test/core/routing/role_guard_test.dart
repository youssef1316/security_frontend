import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/routing/role_guard.dart';
import 'package:frontend/core/routing/routes.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';

import '../../support/harness.dart';

SessionState signedIn(AppUser user) => SessionSignedIn(user);

String? redirect(SessionState s, String path) =>
    roleRedirect(s, Uri.parse(path));

/// One path under every guard prefix.
const prefixPaths = {
  '/student/courses': {Role.student},
  '/student/grades': {Role.student},
  '/staff/offerings': {Role.ta, Role.lecturer},
  '/director/offerings': {Role.courseDirector},
  '/director/courses/new': {Role.courseDirector},
  '/director/offerings/o1/assignments': {Role.courseDirector},
  '/director/offerings/o1/staff': {Role.courseDirector},
  '/director/courses/c1/offerings/new': {Role.courseDirector},
  '/students-admin/offerings': {Role.studentsAdmin},
  '/students-admin/offerings/o1/enrolments': {Role.studentsAdmin},
  '/admin/users': {Role.systemAdmin},
  '/admin/security/incidents': {Role.systemAdmin},
  '/admin/reports/access': {Role.systemAdmin},
  '/offerings/o1/materials': {
    Role.student,
    Role.ta,
    Role.lecturer,
    Role.courseDirector,
  },
  '/offerings/o1/gradebook': {
    Role.student,
    Role.ta,
    Role.lecturer,
    Role.courseDirector,
  },
  '/offerings/o1/assignments/a1/submissions': {
    Role.student,
    Role.ta,
    Role.lecturer,
    Role.courseDirector,
  },
};

const openPaths = [
  '/403',
  '/account',
  '/announcements',
  '/security-guidance',
  '/change-password',
];

/// A concrete path for every route pattern.
List<String> allConcretePaths() => [
  for (final pattern in Routes.patterns)
    pattern
        .replaceAll(':offeringId', 'o1')
        .replaceAll(':assignmentId', 'a1')
        .replaceAll(':courseId', 'c1')
        .replaceAll(':id', 'u1'),
];

void main() {
  group('roles x prefixes', () {
    for (final role in Role.values) {
      test('single-role ${role.apiName}', () {
        final user = makeUser(global: {role});
        for (final entry in prefixPaths.entries) {
          final expected = entry.value.contains(role) ? null : '/403';
          expect(
            redirect(signedIn(user), entry.key),
            expected,
            reason: '${role.apiName} on ${entry.key}',
          );
        }
        for (final path in openPaths) {
          expect(redirect(signedIn(user), path), isNull, reason: path);
        }
      });
    }

    test('a course-scoped role counts (TA on one offering)', () {
      final user = makeUser(
        global: {},
        offering: const [OfferingRole('o1', Role.ta)],
      );
      expect(redirect(signedIn(user), '/staff/offerings'), isNull);
      expect(redirect(signedIn(user), '/offerings/o1/materials'), isNull);
      expect(redirect(signedIn(user), '/student/courses'), '/403');
    });

    test('a multi-role user may open the pages of every role', () {
      final user = makeUser(global: {Role.lecturer, Role.student});
      expect(redirect(signedIn(user), '/staff/offerings'), isNull);
      expect(redirect(signedIn(user), '/student/courses'), isNull);
      expect(redirect(signedIn(user), '/admin/users'), '/403');
      expect(redirect(signedIn(user), '/director/offerings'), '/403');
    });
  });

  group('whole segments only', () {
    test('/students-admin is not /student', () {
      final student = makeUser(global: {Role.student});
      expect(redirect(signedIn(student), '/students-admin/offerings'), '/403');
      final sa = makeUser(global: {Role.studentsAdmin});
      expect(redirect(signedIn(sa), '/student/courses'), '/403');
      expect(redirect(signedIn(sa), '/students-admin/offerings'), isNull);
    });

    test('/administrator is not /admin', () {
      final student = makeUser(global: {Role.student});
      // No prefix rule for "administrator": the guard leaves it to the router
      // (a 404 page). It is not treated as the admin area.
      expect(redirect(signedIn(student), '/administrator'), isNull);
      expect(redirect(signedIn(student), '/administrator/users'), isNull);
      final admin = makeUser(global: {Role.systemAdmin});
      expect(redirect(signedIn(admin), '/administrator'), isNull);
      expect(redirect(signedIn(student), '/admin/users'), '/403');
    });

    test('case, encoding and a trailing slash cannot dodge a rule', () {
      final student = makeUser(global: {Role.student});
      expect(redirect(signedIn(student), '/Admin/users'), '/403');
      expect(redirect(signedIn(student), '/%61dmin/users'), '/403');
      expect(redirect(signedIn(student), '/admin/'), '/403');
      expect(redirect(signedIn(student), '/admin'), '/403');
    });
  });

  group('signed out', () {
    test('protected paths go to /login, without ?from= by default', () {
      for (final path in allConcretePaths()) {
        if (path == '/login' || path == '/security-guidance') continue;
        expect(
          redirect(const SessionSignedOut(), path),
          '/login',
          reason: path,
        );
      }
      expect(redirect(const SessionSignedOut(), '/not-a-route'), '/login');
    });

    test('keepFrom adds ?from= for a known protected route only', () {
      const s = SessionSignedOut(keepFrom: true);
      expect(redirect(s, '/student/grades'), '/login?from=%2Fstudent%2Fgrades');
      expect(
        redirect(s, '/offerings/o1/materials'),
        '/login?from=%2Fofferings%2Fo1%2Fmaterials',
      );
      expect(redirect(s, '/'), '/login');
      expect(redirect(s, '/not-a-route'), '/login');
    });

    test('public routes are allowed', () {
      for (final s in const [
        SessionSignedOut(),
        SessionSignedOut(keepFrom: true, notice: 'x'),
      ]) {
        expect(redirect(s, '/login'), isNull);
        expect(redirect(s, '/security-guidance'), isNull);
      }
    });
  });

  group('unknown and unavailable', () {
    test('stay where they are (the splash shows)', () {
      expect(redirect(const SessionUnknown(), '/student/courses'), isNull);
      expect(redirect(const SessionUnavailable(), '/admin/users'), isNull);
    });
  });

  group('must change the password', () {
    test('every route goes to /change-password except two', () {
      final user = makeUser(global: Role.values.toSet(), mustChange: true);
      for (final path in [
        ...allConcretePaths(),
        '/not-a-route',
        '/admin/users',
      ]) {
        final expected =
            (path == '/change-password' || path == '/security-guidance')
            ? null
            : '/change-password';
        expect(redirect(signedIn(user), path), expected, reason: path);
      }
    });

    test('/login?from=... does not skip it', () {
      final user = makeUser(mustChange: true);
      expect(
        redirect(signedIn(user), '/login?from=%2Fstudent%2Fgrades'),
        '/change-password',
      );
    });
  });

  group('landing', () {
    final landing = {
      Role.systemAdmin: '/admin/users',
      Role.studentsAdmin: '/students-admin/offerings',
      Role.courseDirector: '/director/offerings',
      Role.lecturer: '/staff/offerings',
      Role.ta: '/staff/offerings',
      Role.student: '/student/courses',
    };
    for (final entry in landing.entries) {
      test('${entry.key.apiName}: /login and / go to ${entry.value}', () {
        final user = makeUser(global: {entry.key});
        expect(redirect(signedIn(user), '/login'), entry.value);
        expect(redirect(signedIn(user), '/'), entry.value);
      });
    }

    test('priority: SystemAdmin beats everything, then the order of 9.2', () {
      expect(landingFor(makeUser(global: Role.values.toSet())), '/admin/users');
      expect(
        landingFor(
          makeUser(global: {Role.student, Role.lecturer, Role.courseDirector}),
        ),
        '/director/offerings',
      );
      expect(
        landingFor(makeUser(global: {Role.student, Role.ta})),
        '/staff/offerings',
      );
      expect(
        landingFor(
          makeUser(
            global: {},
            offering: const [OfferingRole('o1', Role.lecturer)],
          ),
        ),
        '/staff/offerings',
      );
    });

    test('a user with no known role lands on /403', () {
      final user = makeUser(global: {});
      expect(landingFor(user), '/403');
      expect(redirect(signedIn(user), '/'), '/403');
    });

    test('a safe from= wins, an unsafe or forbidden one does not', () {
      final student = makeUser(global: {Role.student});
      expect(
        redirect(signedIn(student), '/login?from=%2Fstudent%2Fgrades'),
        '/student/grades',
      );
      expect(
        redirect(signedIn(student), '/login?from=%2F%2Fevil.com'),
        '/student/courses',
      );
      expect(
        redirect(signedIn(student), '/login?from=%2Fadmin%2Fusers'),
        '/student/courses',
      );
    });
  });
}
