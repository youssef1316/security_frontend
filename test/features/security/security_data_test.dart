import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/features/security/data/datasources/security_remote_data_source.dart';
import 'package:frontend/features/security/data/models/access_report_dtos.dart';
import 'package:frontend/features/security/data/models/security_dtos.dart';
import 'package:frontend/features/security/data/repositories/security_repository_impl.dart';
import 'package:frontend/features/security/domain/entities/report_queries.dart';
import 'package:frontend/features/security/domain/entities/report_span.dart';

import '../student_support.dart' show errFailure, okValue;

class _Adapter implements HttpClientAdapter {
  _Adapter(this.answer);

  final (int, String) Function(Uri uri) answer;
  final List<Uri> sent = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sent.add(options.uri);
    final (status, body) = answer(options.uri);
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Adapter adapter) =>
    Dio(BaseOptions(validateStatus: (s) => s != null && s >= 200 && s < 300))
      ..httpClientAdapter = adapter;

String _emptyPage({int pageSize = 20}) => jsonEncode({
  'items': <Object?>[],
  'page': 1,
  'pageSize': pageSize,
  'totalCount': 0,
  'totalPages': 0,
});

String _emptyAccessPage() => jsonEncode({
  'from': '2026-11-01T00:00:00+00:00',
  'to': '2026-11-08T00:00:00+00:00',
  'generatedAt': '2026-11-08T10:00:00+00:00',
  'maxItemsPerSection': 25,
  'page': 1,
  'pageSize': 10,
  'totalCount': 0,
  'items': <Object?>[],
});

({SecurityRemoteDataSource remote, _Adapter adapter}) _setup([
  String Function(Uri uri)? body,
]) {
  final adapter = _Adapter(
    (uri) => (
      200,
      body?.call(uri) ??
          (uri.path.endsWith('/access') ? _emptyAccessPage() : _emptyPage()),
    ),
  );
  return (remote: SecurityRemoteDataSource(_dio(adapter)), adapter: adapter);
}

void main() {
  group('ReportSpan', () {
    test('the end day is included: to is the day after, exclusive', () {
      final span = ReportSpan.ofDays(
        DateTime(2026, 1, 1, 15),
        DateTime(2026, 1, 10, 3),
      );
      expect(span.from, DateTime.utc(2026, 1, 1));
      expect(span.toExclusive, DateTime.utc(2026, 1, 11));
    });

    test('the day after the last day of a month and a year', () {
      expect(
        ReportSpan.ofDays(
          DateTime(2026, 1, 31),
          DateTime(2026, 1, 31),
        ).toExclusive,
        DateTime.utc(2026, 2),
      );
      expect(
        ReportSpan.ofDays(
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 31),
        ).toExclusive,
        DateTime.utc(2027),
      );
    });
  });

  group('query building: the exact keys per route', () {
    final span = ReportSpan.ofDays(
      DateTime(2026, 11, 1),
      DateTime(2026, 11, 7),
    );

    test('incidents', () async {
      final s = _setup();
      await s.remote.incidents(
        IncidentQuery(
          span: span,
          type: IncidentType.lockout,
          userId: '123e4567-e89b-12d3-a456-426614174000',
          ip: '10.0.0.1',
        ),
        page: 2,
        pageSize: 20,
      );
      final uri = s.adapter.sent.single;
      expect(uri.path, '/api/admin/security/incidents');
      expect(uri.queryParameters, {
        'from': '2026-11-01T00:00:00.000Z',
        'to': '2026-11-08T00:00:00.000Z',
        'type': 'lockout',
        'userId': '123e4567-e89b-12d3-a456-426614174000',
        'ip': '10.0.0.1',
        'page': '2',
        'pageSize': '20',
      });
    });

    test('login attempts', () async {
      final s = _setup();
      await s.remote.loginAttempts(
        LoginAttemptQuery(
          span: span,
          email: 'bob',
          ip: '::1',
          outcome: LoginOutcome.failure,
        ),
        page: 1,
        pageSize: 20,
      );
      final uri = s.adapter.sent.single;
      expect(uri.path, '/api/admin/security/login-attempts');
      expect(uri.queryParameters, {
        'from': '2026-11-01T00:00:00.000Z',
        'to': '2026-11-08T00:00:00.000Z',
        'email': 'bob',
        'ip': '::1',
        'outcome': 'failure',
        'page': '1',
        'pageSize': '20',
      });
    });

    test('audit logs', () async {
      final s = _setup();
      await s.remote.auditLogs(
        AuditQuery(
          span: span,
          action: 'grade.publish',
          userId: '123e4567-e89b-12d3-a456-426614174000',
          entityType: 'Grade',
          ip: '10.0.0.1',
        ),
        page: 3,
        pageSize: 20,
      );
      final uri = s.adapter.sent.single;
      expect(uri.path, '/api/admin/security/audit-logs');
      expect(uri.queryParameters, {
        'from': '2026-11-01T00:00:00.000Z',
        'to': '2026-11-08T00:00:00.000Z',
        'action': 'grade.publish',
        'userId': '123e4567-e89b-12d3-a456-426614174000',
        'entityType': 'Grade',
        'ip': '10.0.0.1',
        'page': '3',
        'pageSize': '20',
      });
    });

    test('access report', () async {
      final s = _setup();
      await s.remote.accessReport(
        AccessQuery(span: span, userId: '123e4567-e89b-12d3-a456-426614174000'),
        page: 1,
        pageSize: 10,
      );
      final uri = s.adapter.sent.single;
      expect(uri.path, '/api/admin/reports/access');
      expect(uri.queryParameters, {
        'from': '2026-11-01T00:00:00.000Z',
        'to': '2026-11-08T00:00:00.000Z',
        'userId': '123e4567-e89b-12d3-a456-426614174000',
        'page': '1',
        'pageSize': '10',
      });
    });

    test('nulls and empty values are dropped: only paging is left', () async {
      final s = _setup();
      await s.remote.incidents(
        const IncidentQuery(userId: '', ip: ''),
        page: 1,
        pageSize: 20,
      );
      await s.remote.loginAttempts(
        const LoginAttemptQuery(email: ''),
        page: 1,
        pageSize: 20,
      );
      await s.remote.auditLogs(
        const AuditQuery(action: ''),
        page: 1,
        pageSize: 20,
      );
      await s.remote.accessReport(
        const AccessQuery(userId: ''),
        page: 1,
        pageSize: 10,
      );
      for (final uri in s.adapter.sent) {
        expect(uri.queryParameters.keys.toSet(), {'page', 'pageSize'});
      }
    });
  });

  group('DTOs read the exact backend names', () {
    test('an incident', () {
      final item = IncidentDto.fromJson({
        'occurredAt': '2026-11-20T09:30:00+00:00',
        'type': 'failed_login_burst_ip',
        'userId': null,
        'email': '<b>x</b>@example.com',
        'ipAddress': '10.0.0.7',
        'correlationId': 'c-1',
        'count': 12,
        'detail': 'POST /api/auth/login 401',
      }).toEntity();
      expect(item.occurredAt, DateTime.utc(2026, 11, 20, 9, 30));
      expect(item.type, IncidentType.failedLoginBurstIp);
      expect(item.email, '<b>x</b>@example.com');
      expect(item.count, 12);
      expect(item.userId, isNull);
    });

    test('an unknown incident type is null, not guessed', () {
      final item = IncidentDto.fromJson({
        'occurredAt': '2026-11-20T09:30:00Z',
        'type': 'new_kind',
      }).toEntity();
      expect(item.type, isNull);
      expect(item.count, isNull);
    });

    test('a login attempt', () {
      final item = LoginAttemptDto.fromJson({
        'id': 7,
        'attemptedAt': '2026-11-20T08:00:00Z',
        'normalizedEmail': 'a@example.com',
        'userId': '123e4567-e89b-12d3-a456-426614174000',
        'ipAddress': null,
        'succeeded': false,
        'failureReason': 'bad_password',
      }).toEntity();
      expect(item.id, 7);
      expect(item.email, 'a@example.com');
      expect(item.succeeded, isFalse);
      expect(item.failureReason, 'bad_password');
      expect(item.ipAddress, isNull);
    });

    test('an audit row keeps the values as they are, null stays null', () {
      final withValues = AuditLogDto.fromJson({
        'id': 1,
        'occurredAt': '2026-11-20T07:00:00Z',
        'userId': null,
        'userEmail': 'admin@example.com',
        'action': 'user.update',
        'entityType': 'User',
        'entityId': 'e1',
        'ipAddress': '10.0.0.1',
        'correlationId': 'c',
        'oldValues': {'fullName': 'Old'},
        'newValues': {
          'fullName': '<script>alert(1)</script>',
          'tags': [1, 2],
        },
      }).toEntity();
      expect(withValues.oldValues, {'fullName': 'Old'});
      expect(withValues.newValues, {
        'fullName': '<script>alert(1)</script>',
        'tags': [1, 2],
      });

      final grade = AuditLogDto.fromJson({
        'id': 2,
        'occurredAt': '2026-11-20T07:00:00Z',
        'action': 'grade.publish',
        'entityType': 'Grade',
        'entityId': 'g1',
        'oldValues': null,
        'newValues': null,
      }).toEntity();
      expect(grade.oldValues, isNull);
      expect(grade.newValues, isNull);
      expect(grade.userEmail, isNull);
    });

    test('an access report user with all nested sections', () {
      final user = AccessUserReportDto.fromJson({
        'userId': '123e4567-e89b-12d3-a456-426614174000',
        'email': 'c@example.com',
        'fullName': 'Carol',
        'isActive': true,
        'roles': [
          {
            'role': 'Lecturer',
            'scope': 'course',
            'offeringId': 'o1',
            'courseCode': 'CS101',
            'academicYear': '2026/27',
            'term': 'Autumn',
            'validFrom': '2026-09-01T00:00:00+00:00',
            'validUntil': '2027-01-31T00:00:00+00:00',
            'isCurrent': true,
            'assignedBy': '9b2d7f1e-4c3a-4e8b-8f6d-0a1b2c3d4e5f',
            'assignedByEmail': 'boss@example.com',
          },
          {
            'role': 'SystemAdmin',
            'scope': 'global',
            'offeringId': null,
            'courseCode': null,
            'academicYear': null,
            'term': null,
            'validFrom': '2026-01-01T00:00:00+00:00',
            'validUntil': null,
            'isCurrent': true,
            'assignedBy': null,
            'assignedByEmail': null,
          },
        ],
        'sessions': {
          'total': 31,
          'items': [
            {
              'createdAt': '2026-11-01T08:00:00+00:00',
              'lastSeenAt': '2026-11-01T09:00:00+00:00',
              'ipAddress': '10.0.0.1',
              'revokedAt': '2026-11-01T10:00:00+00:00',
            },
          ],
        },
        'loginAttempts': {
          'succeeded': 9,
          'failed': 2,
          'items': [
            {
              'attemptedAt': '2026-11-02T08:00:00+00:00',
              'ipAddress': null,
              'succeeded': false,
              'failureReason': 'bad_password',
            },
          ],
        },
        'privilegedActions': {
          'total': 120,
          'items': [
            {
              'occurredAt': '2026-11-03T08:00:00+00:00',
              'action': 'grade.publish',
              'entityType': 'Grade',
              'entityId': 'g1',
              'ipAddress': '10.0.0.1',
              'correlationId': 'c1',
            },
          ],
        },
        'accessDeniedCount': 5,
      }).toEntity();
      expect(user.email, 'c@example.com');
      expect(user.roles, hasLength(2));
      expect(user.roles[0].courseCode, 'CS101');
      expect(user.roles[0].academicYear, '2026/27');
      expect(user.roles[0].term, 'Autumn');
      expect(user.roles[0].validUntil, DateTime.utc(2027, 1, 31));
      expect(user.roles[0].assignedByEmail, 'boss@example.com');
      expect(user.roles[1].validUntil, isNull);
      expect(user.roles[1].offeringId, isNull);
      expect(user.sessionsTotal, 31);
      expect(user.sessions.single.revokedAt, DateTime.utc(2026, 11, 1, 10));
      expect(user.loginsSucceeded, 9);
      expect(user.loginsFailed, 2);
      expect(user.logins.single.failureReason, 'bad_password');
      expect(user.actionsTotal, 120);
      expect(user.actions.single.action, 'grade.publish');
      expect(user.accessDeniedCount, 5);
    });

    test(
      'the access report page has no totalPages: it is worked out',
      () async {
        final s = _setup(
          (uri) => jsonEncode({
            'from': '2026-11-01T00:00:00+00:00',
            'to': '2026-11-08T00:00:00+00:00',
            'generatedAt': '2026-11-08T10:00:00+00:00',
            'maxItemsPerSection': 25,
            'page': 2,
            'pageSize': 10,
            'totalCount': 23,
            'items': <Object?>[],
          }),
        );
        final repo = SecurityRepositoryImpl(s.remote);
        final page = okValue(
          await repo.accessReport(const AccessQuery(), page: 2, pageSize: 10),
        );
        expect(page.totalPages, 3);
        expect(page.totalCount, 23);
        expect(page.page, 2);
      },
    );
  });

  group('failures', () {
    test('a 400 with field errors becomes a ValidationFailure', () async {
      final adapter = _Adapter(
        (uri) => (
          400,
          jsonEncode({
            'status': 400,
            'code': 'report.window_invalid',
            'errors': {
              'from': ['The time window may not be longer than 90 days.'],
            },
          }),
        ),
      );
      final repo = SecurityRepositoryImpl(
        SecurityRemoteDataSource(_dio(adapter)),
      );
      final failure = errFailure(
        await repo.incidents(const IncidentQuery(), page: 1, pageSize: 20),
      );
      expect(failure, isA<ValidationFailure>());
      expect((failure as ValidationFailure).fieldErrors.keys, ['from']);
    });

    test('a wrong body shape is a ServerFailure', () async {
      final adapter = _Adapter((uri) => (200, '{"items": 5}'));
      final repo = SecurityRepositoryImpl(
        SecurityRemoteDataSource(_dio(adapter)),
      );
      final failure = errFailure(
        await repo.auditLogs(const AuditQuery(), page: 1, pageSize: 20),
      );
      expect(failure, isA<ServerFailure>());
    });
  });
}
