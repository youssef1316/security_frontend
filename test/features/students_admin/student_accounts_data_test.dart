import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:frontend/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:frontend/features/admin/domain/accounts_scope.dart';
import 'package:frontend/features/admin/domain/entities/new_account_input.dart';
import 'package:frontend/features/admin/domain/entities/user_patch.dart';

import '../student_support.dart' show okValue;
import '../admin/admin_support.dart' show secretPassword;

class _Sent {
  _Sent(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final String body;
}

class _Adapter implements HttpClientAdapter {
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
    sent.add(_Sent(options.method, options.uri, utf8.decode(chunks)));
    final path = options.uri.path;
    var status = 200;
    Object? body = <String, Object?>{};
    if (options.method == 'GET') {
      body = {
        'items': [_user('s1')],
        'page': 1,
        'pageSize': 20,
        'totalCount': 1,
        'totalPages': 1,
      };
    } else if (options.method == 'POST' &&
        path.endsWith('/temporary-password')) {
      body = {
        'userId': 's1',
        'temporaryPassword': secretPassword,
        'temporaryPasswordExpiresAt': '2026-09-04T08:00:00Z',
      };
    } else if (options.method == 'POST' && path.endsWith('/sessions/revoke')) {
      body = {'revokedCount': 3};
    } else if (options.method == 'POST') {
      status = 201;
      body = {
        'user': _user('s9'),
        'temporaryPassword': secretPassword,
        'temporaryPasswordExpiresAt': '2026-09-04T08:00:00Z',
      };
    } else if (options.method == 'PATCH') {
      body = _user('s1');
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> _user(String id) => {
  'id': id,
  'email': 's@example.com',
  'fullName': 'Stella Student',
  'universityId': 'U1',
  'departmentId': null,
  'isActive': true,
  'mustChangePassword': true,
  'isLockedOut': false,
  'createdAt': '2026-09-01T08:00:00+00:00',
  'roles': [
    {'role': 'Student', 'scopeType': 'global', 'scopeId': null},
  ],
};

Dio _dio(_Adapter adapter) => Dio(
  BaseOptions(
    validateStatus: (s) => s != null && s >= 200 && s < 300,
    contentType: Headers.jsonContentType,
  ),
)..httpClientAdapter = adapter;

void main() {
  late _Adapter adapter;
  late AdminRepositoryImpl repo;
  const base = '/api/students-admin/students/accounts';

  setUp(() {
    adapter = _Adapter();
    repo = AdminRepositoryImpl(
      AdminRemoteDataSource(_dio(adapter), scope: AccountsScope.students),
    );
  });

  group('the student-account data source', () {
    test('list: GET with q, page and pageSize', () async {
      final page = okValue(
        await repo.listUsers(query: 'stel', page: 2, pageSize: 20),
      );
      expect(page.items.single.id, 's1');
      final s = adapter.sent.single;
      expect(s.method, 'GET');
      expect(s.uri.path, base);
      expect(s.uri.queryParameters, {
        'q': 'stel',
        'page': '2',
        'pageSize': '20',
      });
    });

    test(
      'create: POST with no role key, even when a marker is given',
      () async {
        final created = okValue(
          await repo.createUser(
            const NewAccountInput(
              email: 's@example.com',
              fullName: 'Stella Student',
              marker: AccountMarker.lecturer,
              universityId: 'U1',
            ),
          ),
        );
        expect(created.password.value, secretPassword);
        final s = adapter.sent.single;
        expect(s.method, 'POST');
        expect(s.uri.path, base);
        // The body never has a role key (the server always gives Student).
        final body = jsonDecode(s.body) as Map<String, Object?>;
        expect(body.keys.toSet(), {'email', 'fullName', 'universityId'});
      },
    );

    test('update: PATCH the account path with only the changed keys', () async {
      okValue(await repo.updateUser('s1', const UserPatch(isActive: false)));
      final s = adapter.sent.single;
      expect(s.method, 'PATCH');
      expect(s.uri.path, '$base/s1');
      expect(jsonDecode(s.body), {'isActive': false});
    });

    test('reset: POST /temporary-password with no body', () async {
      final issued = okValue(await repo.resetTemporaryPassword('s1'));
      expect(issued.value, secretPassword);
      final s = adapter.sent.single;
      expect(s.method, 'POST');
      expect(s.uri.path, '$base/s1/temporary-password');
      expect(s.body, isEmpty);
    });

    test('force logout: POST /sessions/revoke gives the count', () async {
      expect(okValue(await repo.revokeSessions('s1')), 3);
      final s = adapter.sent.single;
      expect(s.method, 'POST');
      expect(s.uri.path, '$base/s1/sessions/revoke');
    });

    test('there is no role route: assign and remove are never sent', () {
      expect(
        () => AdminRemoteDataSource(
          _dio(adapter),
          scope: AccountsScope.students,
        ).assignRole('s1', Role.systemAdmin),
        throwsUnsupportedError,
      );
      expect(
        () => AdminRemoteDataSource(
          _dio(adapter),
          scope: AccountsScope.students,
        ).revokeRole('s1', Role.systemAdmin),
        throwsUnsupportedError,
      );
      expect(adapter.sent, isEmpty);
    });

    test('an unsafe id is refused before any request', () {
      expect(() => repo.revokeSessions('..'), throwsArgumentError);
      expect(adapter.sent, isEmpty);
    });

    test('the System Admin data source still uses /api/admin/users', () async {
      final admin = AdminRepositoryImpl(AdminRemoteDataSource(_dio(adapter)));
      await admin.listUsers();
      await admin.revokeSessions('s1');
      expect(adapter.sent.map((s) => s.uri.path), [
        '/api/admin/users',
        '/api/admin/users/s1/sessions/revoke',
      ]);
    });
  });
}
