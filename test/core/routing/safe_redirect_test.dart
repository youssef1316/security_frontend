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
      expect(Routes.offeringMaterials('a/b'), '/offerings/a%2Fb/materials');
      expect(
        Routes.assignmentSubmissions('o 1', 'a1'),
        '/offerings/o%201/assignments/a1/submissions',
      );
      expect(Routes.user('x'), '/admin/users/x');
      expect(() => Routes.offeringMaterials('..'), throwsArgumentError);
      expect(() => Routes.offeringMaterials(''), throwsArgumentError);
    });

    test('there is no /activate route', () {
      expect(matchesKnownRoute('/activate'), isFalse);
      expect(Routes.patterns.any((p) => p.contains('activate')), isFalse);
    });

    test('builders produce known routes', () {
      for (final path in [
        Routes.offeringMaterials('o1'),
        Routes.offeringAssignments('o1'),
        Routes.offeringAnnouncements('o1'),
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
