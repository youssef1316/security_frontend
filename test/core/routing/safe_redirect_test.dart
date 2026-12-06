import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/routing/routes.dart';
import 'package:frontend/core/routing/safe_redirect.dart';

import '../../support/harness.dart';

void main() {
  final student = makeUser(global: {Role.student});
  final admin = makeUser(global: {Role.systemAdmin});

  group('safeFrom accepts', () {
    test('a known path the role may open', () {
      expect(safeFrom('/student/grades', student), '/student/grades');
      expect(
        safeFrom('/offerings/o1/materials', student),
        '/offerings/o1/materials',
      );
      expect(safeFrom('/account', student), '/account');
      expect(safeFrom('/admin/users/abc', admin), '/admin/users/abc');
    });

    test('and drops a query or fragment', () {
      expect(safeFrom('/student/grades?x=1#top', student), '/student/grades');
    });
  });

  group('safeFrom rejects', () {
    const bad = <String, String?>{
      'null': null,
      'empty': '',
      'protocol-relative': '//evil.com',
      'slash backslash': r'/\evil.com',
      'absolute url': 'https://evil.com',
      'javascript scheme': 'javascript:alert(1)',
      'no leading slash': 'student/grades',
      'unknown path': '/not-a-route',
      '/login with query': '/login?x',
      '/login': '/login',
      'root': '/',
      'at sign': '/student/grades@evil.com',
      'backslash inside': r'/student\grades',
      'newline': '/student/grades\n',
      'tab': '/student/grades\t',
      'nul': '/student/grades\u0000',
      'dot dot': '/offerings/../materials',
      'dot segment': '/offerings/./materials',
      'extra segment': '/student/grades/extra',
      'encoded double slash': '/%2F%2Fevil.com',
    };
    for (final entry in bad.entries) {
      test(entry.key, () {
        expect(safeFrom(entry.value, student), isNull);
      });
    }

    test('a path the role cannot open', () {
      expect(safeFrom('/admin/users', student), isNull);
      expect(safeFrom('/staff/offerings', student), isNull);
      expect(safeFrom('/students-admin/offerings', student), isNull);
    });

    test('a very long value', () {
      expect(safeFrom('/student/${'a' * 600}', student), isNull);
    });
  });

  group('Routes', () {
    test('builders encode ids as one segment', () {
      expect(Routes.offeringWeeks('a/b'), '/offerings/a%2Fb/weeks');
      expect(
        Routes.assignmentSubmissions('o 1', 'a1'),
        '/offerings/o%201/assignments/a1/submissions',
      );
      expect(Routes.user('x'), '/admin/users/x');
      expect(() => Routes.offeringWeeks('..'), throwsArgumentError);
      expect(() => Routes.offeringWeeks(''), throwsArgumentError);
      expect(Routes.offeringWeek('o1', 3), '/offerings/o1/weeks/3');
      expect(Routes.offeringWeek('o1', null), '/offerings/o1/weeks/general');
    });

    test('parseWeek reads a week number or general, nothing else', () {
      expect(Routes.parseWeek('1'), 1);
      expect(Routes.parseWeek('12'), 12);
      expect(Routes.parseWeek('general'), isNull);
      for (final bad in ['0', '-1', '01', 'x', '', '1.5']) {
        expect(() => Routes.parseWeek(bad), throwsFormatException, reason: bad);
      }
    });

    test('there is no /activate route', () {
      expect(matchesKnownRoute('/activate'), isFalse);
      expect(Routes.patterns.any((p) => p.contains('activate')), isFalse);
    });

    test('builders produce known routes', () {
      for (final path in [
        Routes.offeringWeeks('o1'),
        Routes.offeringWeek('o1', 1),
        Routes.offeringWeek('o1', null),
        Routes.offeringAssignments('o1'),
        Routes.offeringAnnouncements('o1'),
        Routes.offeringGradebook('o1'),
        Routes.assignment('o1', 'a1'),
        Routes.assignmentSubmissions('o1', 'a1'),
        Routes.offeringStaff('o1'),
        Routes.directorAssignments('o1'),
        Routes.newOffering('c1'),
        Routes.offeringEnrolments('o1'),
        Routes.user('u1'),
      ]) {
        expect(matchesKnownRoute(path), isTrue, reason: path);
      }
    });
  });
}
