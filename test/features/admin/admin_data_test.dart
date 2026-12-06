import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:frontend/features/admin/data/models/admin_dtos.dart';
import 'package:frontend/features/admin/data/models/admin_request_dtos.dart';
import 'package:frontend/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:frontend/features/admin/domain/accounts_scope.dart';
import 'package:frontend/features/admin/domain/admin_rules.dart';
import 'package:frontend/features/admin/domain/entities/admin_user.dart';
import 'package:frontend/features/admin/domain/entities/new_account_input.dart';
import 'package:frontend/features/admin/domain/entities/user_patch.dart';
import 'package:frontend/features/admin/domain/usecases/find_admin_user.dart';
import 'package:frontend/features/announcements/data/datasources/announcement_remote_data_source.dart';
import 'package:frontend/features/announcements/data/repositories/global_announcement_admin_repository_impl.dart';

import '../student_support.dart' show errFailure, okValue;
import 'admin_support.dart';

class _Sent {
  _Sent(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final String body;
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.answer);

  final (int, String) Function(_Sent sent) answer;
  final List<_Sent> sent = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final chunks = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        chunks.addAll(chunk);
      }
    }
    final s = _Sent(options.method, options.uri, utf8.decode(chunks));
    sent.add(s);
    final (status, body) = answer(s);
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        if (body.isNotEmpty)
          Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Adapter adapter) => Dio(
  BaseOptions(
    validateStatus: (s) => s != null && s >= 200 && s < 300,
    contentType: Headers.jsonContentType,
  ),
)..httpClientAdapter = adapter;

Map<String, Object?> _userJson(
  String id, {
  List<Map<String, Object?>>? roles,
  String name = 'Alice <b>x</b>',
}) => {
  'id': id,
  'email': 'a@example.com',
  'fullName': name,
  'universityId': 'U1',
  'departmentId': null,
  'isActive': true,
  'mustChangePassword': true,
  'isLockedOut': false,
  'createdAt': '2026-09-01T08:00:00+00:00',
  'roles':
      roles ??
      [
        {'role': 'Student', 'scopeType': 'global', 'scopeId': null},
        {'role': 'Student', 'scopeType': 'global', 'scopeId': null},
        {'role': 'Wizard', 'scopeType': 'global', 'scopeId': null},
        {'role': 'Lecturer', 'scopeType': 'course', 'scopeId': 'o1'},
      ],
};

Map<String, Object?> _page(List<Object?> items, {int totalPages = 1}) => {
  'items': items,
  'page': 1,
  'pageSize': 20,
  'totalCount': items.length,
  'totalPages': totalPages,
};

void main() {
  group('request bodies carry only client-settable fields', () {
    test('create sends exactly the keys that are set', () {
      final full = CreateUserRequestDto.fromInput(
        const NewAccountInput(
          email: 'a@example.com',
          fullName: 'Alice',
          marker: AccountMarker.ta,
          universityId: 'U1',
          departmentId: 'd1',
        ),
      ).toJson();
      expect(full, {
        'email': 'a@example.com',
        'fullName': 'Alice',
        'role': 'TA',
        'universityId': 'U1',
        'departmentId': 'd1',
      });
      expect(full.keys.toSet(), {
        'email',
        'fullName',
        'role',
        'universityId',
        'departmentId',
      });
    });

    test('create leaves empty optional values out', () {
      final json = CreateUserRequestDto.fromInput(
        const NewAccountInput(email: 'a@example.com', fullName: 'Alice'),
      ).toJson();
      expect(json, {'email': 'a@example.com', 'fullName': 'Alice'});
      for (final key in ['id', 'password', 'isActive', 'roles']) {
        expect(json.containsKey(key), isFalse);
      }
    });

    test('the markers use the API spellings', () {
      expect(AccountMarker.values.map((m) => m.apiName), [
        'Student',
        'TA',
        'Lecturer',
        'CourseDirector',
      ]);
    });

    test('create a CourseDirector sends role and departmentId', () {
      expect(
        CreateUserRequestDto.fromInput(
          const NewAccountInput(
            email: 'cd@example.com',
            fullName: 'Dana',
            marker: AccountMarker.courseDirector,
            departmentId: 'd1',
          ),
        ).toJson(),
        {
          'email': 'cd@example.com',
          'fullName': 'Dana',
          'role': 'CourseDirector',
          'departmentId': 'd1',
        },
      );
    });

    test('a CourseDirector without a department is never built', () {
      for (final department in [null, '', ' ']) {
        expect(
          () => CreateUserRequestDto.fromInput(
            NewAccountInput(
              email: 'cd@example.com',
              fullName: 'Dana',
              marker: AccountMarker.courseDirector,
              departmentId: department,
            ),
          ),
          throwsArgumentError,
        );
      }
    });

    test('update sends only the changed keys', () {
      expect(
        UpdateUserRequestDto.fromPatch(
          const UserPatch(fullName: 'New'),
        ).toJson(),
        {'fullName': 'New'},
      );
      expect(
        UpdateUserRequestDto.fromPatch(
          const UserPatch(isActive: false),
        ).toJson(),
        {'isActive': false},
      );
      expect(
        UpdateUserRequestDto.fromPatch(
          const UserPatch(universityId: 'U2', departmentId: 'd2'),
        ).toJson(),
        {'universityId': 'U2', 'departmentId': 'd2'},
      );
      expect(const UserPatch().isEmpty, isTrue);
    });

    test('the StudentsAdmin and SystemAdmin bodies are exactly {role}', () {
      for (final (role, name) in [
        (Role.studentsAdmin, 'StudentsAdmin'),
        (Role.systemAdmin, 'SystemAdmin'),
      ]) {
        expect(AssignRoleRequestDto(role: role).toJson(), {'role': name});
      }
    });

    test('the CourseDirector body is {role, departmentId}', () {
      expect(
        AssignRoleRequestDto(
          role: Role.courseDirector,
          departmentId: 'd1',
        ).toJson(),
        {'role': 'CourseDirector', 'departmentId': 'd1'},
      );
    });

    test('a CourseDirector without a department is never built', () {
      expect(
        () => AssignRoleRequestDto(role: Role.courseDirector),
        throwsArgumentError,
      );
      expect(
        () =>
            AssignRoleRequestDto(role: Role.courseDirector, departmentId: ' '),
        throwsArgumentError,
      );
    });

    test('StudentsAdmin and SystemAdmin never carry a department', () {
      for (final role in [Role.studentsAdmin, Role.systemAdmin]) {
        expect(
          () => AssignRoleRequestDto(role: role, departmentId: 'd1'),
          throwsArgumentError,
        );
      }
    });

    test('the Lecturer body is exactly {role}', () {
      expect(AssignRoleRequestDto(role: Role.lecturer).toJson(), {
        'role': 'Lecturer',
      });
      expect(
        () => AssignRoleRequestDto(role: Role.lecturer, departmentId: 'd1'),
        throwsArgumentError,
      );
    });

    test('Student and TA can never be put in a role body', () {
      for (final role in [Role.student, Role.ta]) {
        expect(() => AssignRoleRequestDto(role: role), throwsArgumentError);
      }
      expect(assignableRoles, [
        Role.courseDirector,
        Role.lecturer,
        Role.studentsAdmin,
        Role.systemAdmin,
      ]);
    });
  });

  group('response DTOs', () {
    test('the user reads its fields, drops unknown and duplicate roles', () {
      final u = AdminUserDto.fromJson(_userJson('u1')).toEntity();
      expect(u.fullName, 'Alice <b>x</b>');
      expect(u.mustChangePassword, isTrue);
      expect(u.isLockedOut, isFalse);
      expect(u.createdAt, DateTime.utc(2026, 9, 1, 8));
      expect(u.roles, [
        globalRole(Role.student),
        const UserRole(role: Role.lecturer, global: false),
      ]);
      expect(u.readOnlyRoles, hasLength(2));
      expect(u.privilegedGlobalRoles, isEmpty);
    });

    test(
      'a global Lecturer is revocable, a course Lecturer stays read only',
      () {
        final u = adminUser(
          'u1',
          roles: [
            globalRole(Role.lecturer),
            const UserRole(role: Role.lecturer, global: false),
          ],
        );
        expect(u.privilegedGlobalRoles, [Role.lecturer]);
        expect(u.assignableMissing, [
          Role.courseDirector,
          Role.studentsAdmin,
          Role.systemAdmin,
        ]);
        expect(u.readOnlyRoles, [
          const UserRole(role: Role.lecturer, global: false),
        ]);
      },
    );

    test('the created and reset DTOs hide the password when printed', () {
      final created = CreatedUserDto.fromJson({
        'user': _userJson('u1'),
        'temporaryPassword': secretPassword,
        'temporaryPasswordExpiresAt': '2026-09-04T08:00:00Z',
      });
      final reset = TemporaryPasswordDto.fromJson({
        'userId': 'u1',
        'temporaryPassword': secretPassword,
        'temporaryPasswordExpiresAt': '2026-09-04T08:00:00Z',
      });
      for (final text in [
        created.toString(),
        reset.toString(),
        created.toEntity().toString(),
        created.toEntity().password.toString(),
        reset.toEntity().toString(),
      ]) {
        expect(text.contains(secretPassword), isFalse, reason: text);
      }
      expect(created.toEntity().password.value, secretPassword);
      expect(reset.toEntity().expiresAt, DateTime.utc(2026, 9, 4, 8));
    });

    test('a missing password is an error, not an empty secret', () {
      expect(
        () => TemporaryPasswordDto.fromJson({
          'userId': 'u1',
          'temporaryPassword': '',
          'temporaryPasswordExpiresAt': '2026-09-04T08:00:00Z',
        }),
        throwsFormatException,
      );
    });

    test('the revoked count must be a whole number', () {
      expect(SessionsRevokedDto.fromJson({'revokedCount': 3}).revokedCount, 3);
      expect(
        () => SessionsRevokedDto.fromJson({'revokedCount': '3'}),
        throwsFormatException,
      );
    });
  });

  group('field rules', () {
    test('full name', () {
      expect(checkFullName(''), TextProblem.empty);
      expect(checkFullName('a' * 200), isNull);
      expect(checkFullName('a' * 201), TextProblem.tooLong);
      expect(checkFullName('a\u0000b'), TextProblem.controlCharacter);
    });

    test('university id', () {
      expect(checkUniversityId('U-1.2_3'), isNull);
      expect(checkUniversityId('a' * 21), TextProblem.tooLong);
      expect(checkUniversityId('a b'), TextProblem.badCharacters);
      expect(checkUniversityId('<b>'), TextProblem.badCharacters);
    });

    test('search text', () {
      expect(checkUserQuery('a' * 100), isNull);
      expect(checkUserQuery('a' * 101), TextProblem.tooLong);
      expect(checkUserQuery('a\nb'), TextProblem.controlCharacter);
    });
  });

  group('admin repository', () {
    late _Adapter adapter;
    late AdminRepositoryImpl repo;

    setUp(() {
      adapter = _Adapter((s) {
        final path = s.uri.path;
        if (s.method == 'GET' && path == '/api/admin/users') {
          return (200, jsonEncode(_page([_userJson('u1')])));
        }
        if (s.method == 'POST' && path == '/api/admin/users') {
          return (
            201,
            jsonEncode({
              'user': _userJson('u9'),
              'temporaryPassword': secretPassword,
              'temporaryPasswordExpiresAt': '2026-09-04T08:00:00Z',
            }),
          );
        }
        if (s.method == 'POST' && path.endsWith('/temporary-password')) {
          return (
            200,
            jsonEncode({
              'userId': 'u1',
              'temporaryPassword': secretPassword,
              'temporaryPasswordExpiresAt': '2026-09-04T08:00:00Z',
            }),
          );
        }
        if (s.method == 'POST' && path.endsWith('/sessions/revoke')) {
          return (200, jsonEncode({'revokedCount': 4}));
        }
        if (s.method == 'POST' && path.endsWith('/roles')) {
          return (200, jsonEncode(_userJson('u1')));
        }
        if (s.method == 'PATCH') return (200, jsonEncode(_userJson('u1')));
        if (s.method == 'DELETE') return (204, '');
        return (404, '');
      });
      repo = AdminRepositoryImpl(AdminRemoteDataSource(_dio(adapter)));
    });

    test('list: GET with q, page and pageSize', () async {
      final page = okValue(
        await repo.listUsers(query: 'ali ce', page: 2, pageSize: 20),
      );
      expect(page.items.single.id, 'u1');
      final s = adapter.sent.single;
      expect(s.method, 'GET');
      expect(s.uri.path, '/api/admin/users');
      expect(s.uri.queryParameters, {
        'q': 'ali ce',
        'page': '2',
        'pageSize': '20',
      });
    });

    test('list: no q when there is none', () async {
      await repo.listUsers(page: 1, pageSize: 20);
      expect(adapter.sent.single.uri.queryParameters.containsKey('q'), false);
    });

    test(
      'create: POST /api/admin/users with the body and the secret back',
      () async {
        final result = okValue(
          await repo.createUser(
            const NewAccountInput(
              email: 'a@example.com',
              fullName: 'Alice',
              marker: AccountMarker.student,
            ),
          ),
        );
        expect(result.password.value, secretPassword);
        final s = adapter.sent.single;
        expect(s.method, 'POST');
        expect(s.uri.path, '/api/admin/users');
        expect(jsonDecode(s.body), {
          'email': 'a@example.com',
          'fullName': 'Alice',
          'role': 'Student',
        });
      },
    );

    test(
      'update: PATCH /api/admin/users/{id} with only changed keys',
      () async {
        await repo.updateUser('u/1 x', const UserPatch(isActive: false));
        final s = adapter.sent.single;
        expect(s.method, 'PATCH');
        expect(s.uri.path, '/api/admin/users/u%2F1%20x');
        expect(jsonDecode(s.body), {'isActive': false});
      },
    );

    test('assign: POST /roles with {role}', () async {
      await repo.assignRole('u1', Role.studentsAdmin);
      final s = adapter.sent.single;
      expect(s.method, 'POST');
      expect(s.uri.path, '/api/admin/users/u1/roles');
      expect(jsonDecode(s.body), {'role': 'StudentsAdmin'});
    });

    test(
      'assign CourseDirector: POST /roles with {role, departmentId}',
      () async {
        await repo.assignRole('u1', Role.courseDirector, departmentId: 'd1');
        final s = adapter.sent.single;
        expect(s.method, 'POST');
        expect(s.uri.path, '/api/admin/users/u1/roles');
        expect(jsonDecode(s.body), {
          'role': 'CourseDirector',
          'departmentId': 'd1',
        });
      },
    );

    test('revoke: DELETE /roles/{role} with the API name', () async {
      await repo.revokeRole('u1', Role.courseDirector);
      final s = adapter.sent.single;
      expect(s.method, 'DELETE');
      expect(s.uri.path, '/api/admin/users/u1/roles/CourseDirector');
      expect(s.body, isEmpty);
    });

    test('assign Lecturer: POST /roles with {role} only', () async {
      await repo.assignRole('u1', Role.lecturer);
      final s = adapter.sent.single;
      expect(s.method, 'POST');
      expect(s.uri.path, '/api/admin/users/u1/roles');
      expect(jsonDecode(s.body), {'role': 'Lecturer'});
    });

    test('revoke Lecturer: DELETE /roles/Lecturer', () async {
      await repo.revokeRole('u1', Role.lecturer);
      final s = adapter.sent.single;
      expect(s.method, 'DELETE');
      expect(s.uri.path, '/api/admin/users/u1/roles/Lecturer');
    });

    test('create a CourseDirector: POST with role and departmentId', () async {
      await repo.createUser(
        const NewAccountInput(
          email: 'cd@example.com',
          fullName: 'Dana',
          marker: AccountMarker.courseDirector,
          departmentId: 'd1',
        ),
      );
      final s = adapter.sent.single;
      expect(s.method, 'POST');
      expect(s.uri.path, '/api/admin/users');
      expect(jsonDecode(s.body), {
        'email': 'cd@example.com',
        'fullName': 'Dana',
        'role': 'CourseDirector',
        'departmentId': 'd1',
      });
    });

    test('delete: DELETE /api/admin/users/{id} with no body', () async {
      okValue(await repo.deleteUser('u/1 x'));
      final s = adapter.sent.single;
      expect(s.method, 'DELETE');
      expect(s.uri.path, '/api/admin/users/u%2F1%20x');
      expect(s.body, isEmpty);
    });

    test('delete keeps the code of a 409 and of a 404', () async {
      for (final (status, code, failure) in [
        (
          409,
          'user.delete_self',
          const ConflictFailure(code: 'user.delete_self'),
        ),
        (
          409,
          'role.last_system_admin',
          const ConflictFailure(code: 'role.last_system_admin'),
        ),
        (
          409,
          'user.directs_active_offerings',
          const ConflictFailure(code: 'user.directs_active_offerings'),
        ),
        (404, 'user.not_found', const NotFoundFailure(code: 'user.not_found')),
      ]) {
        final r = AdminRepositoryImpl(
          AdminRemoteDataSource(
            _dio(
              _Adapter(
                (s) => (status, jsonEncode({'status': status, 'code': code})),
              ),
            ),
          ),
        );
        expect(errFailure(await r.deleteUser('u1')), failure, reason: code);
      }
    });

    test('the Students Admin data source never sends a delete', () async {
      final students = _Adapter((s) => (204, ''));
      final remote = AdminRemoteDataSource(
        _dio(students),
        scope: AccountsScope.students,
      );
      await expectLater(remote.deleteUser('u1'), throwsUnsupportedError);
      expect(students.sent, isEmpty);
    });

    test('the Students Admin create never sends a role', () async {
      final students = _Adapter(
        (s) => (
          201,
          jsonEncode({
            'user': _userJson('u9'),
            'temporaryPassword': secretPassword,
            'temporaryPasswordExpiresAt': '2026-09-04T08:00:00Z',
          }),
        ),
      );
      final remote = AdminRemoteDataSource(
        _dio(students),
        scope: AccountsScope.students,
      );
      await remote.create(
        const CreateUserRequestDto(email: 'a@example.com', fullName: 'A'),
      );
      expect(jsonDecode(students.sent.single.body), {
        'email': 'a@example.com',
        'fullName': 'A',
      });
    });

    test('reset: POST /temporary-password with no body', () async {
      final issued = okValue(await repo.resetTemporaryPassword('u1'));
      expect(issued.value, secretPassword);
      final s = adapter.sent.single;
      expect(s.method, 'POST');
      expect(s.uri.path, '/api/admin/users/u1/temporary-password');
      expect(s.body, isEmpty);
    });

    test('force logout: POST /sessions/revoke gives the count', () async {
      expect(okValue(await repo.revokeSessions('u1')), 4);
      final s = adapter.sent.single;
      expect(s.method, 'POST');
      expect(s.uri.path, '/api/admin/users/u1/sessions/revoke');
    });

    test('an unsafe id is refused before any request', () {
      expect(() => repo.revokeSessions('..'), throwsArgumentError);
      expect(adapter.sent, isEmpty);
    });

    test('a 409 keeps its code, a 404 is NotFound', () async {
      final conflict = _Adapter(
        (s) => (
          409,
          jsonEncode({'status': 409, 'code': 'user.last_system_admin'}),
        ),
      );
      final r = AdminRepositoryImpl(AdminRemoteDataSource(_dio(conflict)));
      expect(
        errFailure(await r.updateUser('u1', const UserPatch(isActive: false))),
        const ConflictFailure(code: 'user.last_system_admin'),
      );
      final missing = AdminRepositoryImpl(
        AdminRemoteDataSource(_dio(_Adapter((s) => (404, '')))),
      );
      expect(
        errFailure(await missing.revokeSessions('u1')),
        const NotFoundFailure(),
      );
    });

    test('an unreadable create body is a ServerFailure', () async {
      final bad = AdminRepositoryImpl(
        AdminRemoteDataSource(
          _dio(_Adapter((s) => (201, jsonEncode({'user': 1})))),
        ),
      );
      expect(
        await bad.createUser(
          const NewAccountInput(email: 'a@example.com', fullName: 'A'),
        ),
        isA<Err<Object?>>(),
      );
    });
  });

  group('FindAdminUser', () {
    test('scans pages, matches ids without case, or says not found', () async {
      final repo = FakeAdminRepository(
        users: [for (var i = 0; i < 130; i++) adminUser('U$i', email: 'e$i@x')],
      );
      final find = FindAdminUser(repo);
      expect(okValue(await find('u125')).id, 'U125');
      expect(errFailure(await find('missing')), const NotFoundFailure());
    });

    test('an email hint finds the user with one short request', () async {
      final repo = FakeAdminRepository(
        users: [for (var i = 0; i < 130; i++) adminUser('u$i', email: 'e$i@x')],
      );
      final found = okValue(
        await FindAdminUser(repo)('u99', emailHint: 'e99@x'),
      );
      expect(found.id, 'u99');
      expect(repo.listCalls.first.query, 'e99@x');
      expect(repo.listCalls.length, 1);
    });
  });

  group('global announcement routes', () {
    test(
      'POST sends exactly {title, body}; DELETE uses the encoded id',
      () async {
        final adapter = _Adapter((s) {
          if (s.method == 'POST') {
            return (
              201,
              jsonEncode({
                'id': 'a1',
                'offeringId': null,
                'title': 'T',
                'body': 'B',
                'authorName': 'Admin',
                'publishedAt': '2026-09-02T09:00:00Z',
              }),
            );
          }
          return (204, '');
        });
        final repo = GlobalAnnouncementAdminRepositoryImpl(
          AnnouncementRemoteDataSource(_dio(adapter)),
        );
        okValue(await repo.create(title: 'T', body: 'B'));
        okValue(await repo.delete('a/1'));
        expect(adapter.sent[0].method, 'POST');
        expect(adapter.sent[0].uri.path, '/api/announcements/global');
        expect(jsonDecode(adapter.sent[0].body), {'title': 'T', 'body': 'B'});
        expect((jsonDecode(adapter.sent[0].body) as Map).keys.toSet(), {
          'title',
          'body',
        });
        expect(adapter.sent[1].method, 'DELETE');
        expect(adapter.sent[1].uri.path, '/api/announcements/global/a%2F1');
      },
    );
  });
}
