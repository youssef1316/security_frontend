import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/features/security/domain/entities/report_queries.dart';
import 'package:frontend/features/security/domain/entities/report_span.dart';
import 'package:frontend/features/security/domain/security_rules.dart';
import 'package:frontend/features/security/presentation/viewmodels/access_report_view_models.dart';
import 'package:frontend/features/security/presentation/viewmodels/audit_view_models.dart';
import 'package:frontend/features/security/presentation/viewmodels/incident_view_models.dart';
import 'package:frontend/features/security/presentation/viewmodels/login_attempt_view_models.dart';
import 'package:frontend/features/security/presentation/viewmodels/report_filter_state.dart';
import 'package:frontend/features/security/security_strings.dart';

import 'security_support.dart';

ReportSpan _days(int fromDay, int toDay, {int month = 11}) => ReportSpan.ofDays(
  DateTime(2026, month, fromDay),
  DateTime(2026, month, toDay),
);

/// Reads the list once so that it loads, and keeps it alive.
Future<void> _load<T>(
  ProviderContainer c,
  ProviderListenable<AsyncValue<T>> p,
) async {
  c.listen(p, (_, _) {});
  await Future<void>.delayed(Duration.zero);
}

void main() {
  group('IncidentFiltersViewModel', () {
    test('opens with no filters: the server default window, page 1', () async {
      final repo = FakeSecurityRepository();
      final c = securityContainer(repo);
      await _load(c, incidentListViewModelProvider);
      expect(repo.incidentCalls, hasLength(1));
      final call = repo.incidentCalls.single;
      expect(call.page, 1);
      expect(call.pageSize, reportPageSize);
      expect(call.query.span, isNull);
      expect(call.query.type, isNull);
      expect(call.query.userId, isNull);
      expect(call.query.ip, isNull);
    });

    test('apply trims the text and drops empty values', () async {
      final repo = FakeSecurityRepository();
      final c = securityContainer(repo);
      await _load(c, incidentListViewModelProvider);
      c
          .read(incidentFiltersViewModelProvider.notifier)
          .apply(
            span: _days(1, 10),
            type: IncidentType.lockout,
            userId: '  $uuidA  ',
            ip: '   ',
          );
      await _load(c, incidentListViewModelProvider);
      expect(repo.incidentCalls, hasLength(2));
      final query = repo.incidentCalls.last.query;
      expect(query.span, _days(1, 10));
      expect(query.span!.toExclusive, DateTime.utc(2026, 11, 11));
      expect(query.type, IncidentType.lockout);
      expect(query.userId, uuidA);
      expect(query.ip, isNull);
      expect(repo.incidentCalls.last.page, 1);
    });

    test('a 91-day window is a local error and no request is sent', () async {
      final repo = FakeSecurityRepository();
      final c = securityContainer(repo);
      await _load(c, incidentListViewModelProvider);
      // 1 Jan to 2 Apr inclusive is 92 days.
      c
          .read(incidentFiltersViewModelProvider.notifier)
          .apply(span: ReportSpan.ofDays(DateTime(2026), DateTime(2026, 4, 2)));
      await Future<void>.delayed(Duration.zero);
      final state = c.read(incidentFiltersViewModelProvider);
      expect(state.errors[FilterField.range], contains('90'));
      expect(repo.incidentCalls, hasLength(1));
    });

    test('exactly 91 days inclusive is refused, 90 days is allowed', () async {
      final repo = FakeSecurityRepository();
      final c = securityContainer(repo);
      await _load(c, incidentListViewModelProvider);
      final notifier = c.read(incidentFiltersViewModelProvider.notifier);
      // 1 Jan to 1 Apr inclusive = 91 days.
      notifier.apply(
        span: ReportSpan.ofDays(DateTime(2026), DateTime(2026, 4)),
      );
      expect(c.read(incidentFiltersViewModelProvider).errors, isNotEmpty);
      // 1 Jan to 31 Mar inclusive = 90 days.
      notifier.apply(
        span: ReportSpan.ofDays(DateTime(2026), DateTime(2026, 3, 31)),
      );
      expect(c.read(incidentFiltersViewModelProvider).errors, isEmpty);
      await _load(c, incidentListViewModelProvider);
      expect(repo.incidentCalls, hasLength(2));
    });

    test('a start after the end is a local error and no request', () async {
      final repo = FakeSecurityRepository();
      final c = securityContainer(repo);
      await _load(c, incidentListViewModelProvider);
      c
          .read(incidentFiltersViewModelProvider.notifier)
          .apply(span: _days(10, 1));
      expect(
        c.read(incidentFiltersViewModelProvider).errors[FilterField.range],
        isNotNull,
      );
      expect(repo.incidentCalls, hasLength(1));
    });

    test('one day (start equals end) is a valid window', () async {
      final repo = FakeSecurityRepository();
      final c = securityContainer(repo);
      await _load(c, incidentListViewModelProvider);
      c
          .read(incidentFiltersViewModelProvider.notifier)
          .apply(span: _days(5, 5));
      await _load(c, incidentListViewModelProvider);
      expect(
        repo.incidentCalls.last.query.span!.toExclusive,
        DateTime.utc(2026, 11, 6),
      );
    });

    test(
      'a bad ip and a bad user id are local errors and no request',
      () async {
        final repo = FakeSecurityRepository();
        final c = securityContainer(repo);
        await _load(c, incidentListViewModelProvider);
        c
            .read(incidentFiltersViewModelProvider.notifier)
            .apply(ip: '10.0.0.999', userId: 'not-a-uuid');
        final errors = c.read(incidentFiltersViewModelProvider).errors;
        expect(errors[FilterField.ip], SecurityStrings.badIp);
        expect(errors[FilterField.userId], SecurityStrings.badUserId);
        expect(repo.incidentCalls, hasLength(1));
      },
    );

    test('ip and uuid rules', () {
      for (final ok in [
        '10.0.0.1',
        '::1',
        '2001:db8::ff00:42:8329',
        '255.255.255.255',
      ]) {
        expect(isIpAddress(ok), isTrue, reason: ok);
      }
      for (final bad in [
        '',
        '1234',
        '10.0.0',
        '10.0.0.1/24',
        'fe80::1%eth0',
        '10.0.0.1:80',
        'a.b.c.d',
        '<script>',
        '10.0.0.256',
      ]) {
        expect(isIpAddress(bad), isFalse, reason: bad);
      }
      expect(isUuid(uuidA), isTrue);
      expect(isUuid('123e4567e89b12d3a456426614174000'), isFalse);
      expect(isUuid('$uuidA '), isFalse);
    });

    test(
      'a good apply clears old errors; the same filters load again',
      () async {
        final repo = FakeSecurityRepository();
        final c = securityContainer(repo);
        await _load(c, incidentListViewModelProvider);
        final notifier = c.read(incidentFiltersViewModelProvider.notifier);
        notifier.apply(ip: 'bad');
        expect(c.read(incidentFiltersViewModelProvider).errors, isNotEmpty);
        notifier.apply(ip: '10.0.0.1');
        expect(c.read(incidentFiltersViewModelProvider).errors, isEmpty);
        await _load(c, incidentListViewModelProvider);
        expect(repo.incidentCalls, hasLength(2));
        notifier.apply(ip: '10.0.0.1');
        await _load(c, incidentListViewModelProvider);
        expect(repo.incidentCalls, hasLength(3));
      },
    );

    test('clear drops every filter and starts again at page 1', () async {
      final repo = FakeSecurityRepository()
        ..incidentRows = List.generate(45, (_) => incident());
      final c = securityContainer(repo);
      await _load(c, incidentListViewModelProvider);
      final filters = c.read(incidentFiltersViewModelProvider.notifier);
      filters.apply(ip: '10.0.0.1', span: _days(1, 3));
      await _load(c, incidentListViewModelProvider);
      await c.read(incidentListViewModelProvider.notifier).goToPage(2);
      expect(repo.incidentCalls.last.page, 2);
      filters.clear();
      await _load(c, incidentListViewModelProvider);
      final last = repo.incidentCalls.last;
      expect(last.page, 1);
      expect(last.query.ip, isNull);
      expect(last.query.span, isNull);
    });
  });

  group('paging', () {
    test('goToPage asks for that page with the same filters', () async {
      final repo = FakeSecurityRepository()
        ..incidentRows = List.generate(45, (_) => incident());
      final c = securityContainer(repo);
      await _load(c, incidentListViewModelProvider);
      c.read(incidentFiltersViewModelProvider.notifier).apply(ip: '10.0.0.1');
      await _load(c, incidentListViewModelProvider);
      await c.read(incidentListViewModelProvider.notifier).goToPage(3);
      expect(repo.incidentCalls.last.page, 3);
      expect(repo.incidentCalls.last.query.ip, '10.0.0.1');
      expect(c.read(incidentListViewModelProvider).requireValue.page, 3);
    });

    test('past 10 000 rows: a fixed message and no request', () async {
      final repo = FakeSecurityRepository()..forcedTotalCount = 20000;
      final c = securityContainer(repo);
      await _load(c, incidentListViewModelProvider);
      final calls = repo.incidentCalls.length;
      // 20 per page: page 500 is the last allowed one, 501 is past 10 000.
      await c.read(incidentListViewModelProvider.notifier).goToPage(501);
      expect(repo.incidentCalls, hasLength(calls));
      expect(
        c.read(incidentFiltersViewModelProvider).notice,
        'Narrow the date range or filters to see older rows.',
      );
      await c.read(incidentListViewModelProvider.notifier).goToPage(500);
      expect(repo.incidentCalls.last.page, 500);
      expect(c.read(incidentFiltersViewModelProvider).notice, isNull);
    });

    test('the cap helper', () {
      expect(exceedsReportDepth(500, 20), isFalse);
      expect(exceedsReportDepth(501, 20), isTrue);
      expect(exceedsReportDepth(1000, 10), isFalse);
      expect(exceedsReportDepth(1001, 10), isTrue);
    });
  });

  group('server errors', () {
    test('a 400 keeps the failure; field errors are fixed texts', () async {
      final repo = FakeSecurityRepository()
        ..incidentFailure = const ValidationFailure({
          'from': ['The time window may not be longer than 90 days. <b>x</b>'],
          'Ip': ['whatever the server says'],
        }, code: 'report.window_invalid');
      final c = securityContainer(repo);
      await _load(c, incidentListViewModelProvider);
      final error = c.read(incidentListViewModelProvider).error;
      expect(error, isA<ValidationFailure>());
      final fields = serverFieldErrors(error);
      expect(fields[FilterField.range], SecurityStrings.serverRange);
      expect(fields[FilterField.ip], SecurityStrings.serverIp);
      expect(fields.values.join(), isNot(contains('whatever')));
      expect(fields.values.join(), isNot(contains('<b>')));
    });

    test('a 400 about the page position gives the fixed cap message', () {
      const failure = ValidationFailure({
        'Page': ["'Page' times 'PageSize' may not be more than 10000."],
      });
      expect(
        securityMessage(failure),
        'Narrow the date range or filters to see older rows.',
      );
    });

    test('other failures use the fixed messages', () {
      expect(securityMessage(const NetworkFailure()), contains('Cannot reach'));
      expect(
        securityMessage(const NotFoundFailure()),
        SecurityStrings.userNotFound,
      );
      expect(
        securityMessage(const ValidationFailure({})),
        'Please check the highlighted fields.',
      );
      expect(
        securityMessage(const ServerFailure(null)),
        'Something went wrong.',
      );
    });
  });

  group('LoginAttemptFiltersViewModel', () {
    test('email, ip and outcome reach the request, trimmed', () async {
      final repo = FakeSecurityRepository();
      final c = securityContainer(repo);
      await _load(c, loginAttemptListViewModelProvider);
      c
          .read(loginAttemptFiltersViewModelProvider.notifier)
          .apply(
            span: _days(1, 2),
            email: '  bob@ ',
            ip: ' 10.0.0.1 ',
            outcome: LoginOutcome.success,
          );
      await _load(c, loginAttemptListViewModelProvider);
      final query = repo.loginCalls.last.query;
      expect(query.email, 'bob@');
      expect(query.ip, '10.0.0.1');
      expect(query.outcome, LoginOutcome.success);
      expect(query.span, _days(1, 2));
    });

    test(
      'a bad ip or an email with a control character is a local error',
      () async {
        final repo = FakeSecurityRepository();
        final c = securityContainer(repo);
        await _load(c, loginAttemptListViewModelProvider);
        c
            .read(loginAttemptFiltersViewModelProvider.notifier)
            .apply(ip: 'x', email: 'a\u0007b');
        final errors = c.read(loginAttemptFiltersViewModelProvider).errors;
        expect(errors[FilterField.ip], SecurityStrings.badIp);
        expect(errors[FilterField.email], SecurityStrings.emailChars);
        expect(repo.loginCalls, hasLength(1));
      },
    );

    test('the outcome values are success and failure', () {
      expect(LoginOutcome.success.apiName, 'success');
      expect(LoginOutcome.failure.apiName, 'failure');
    });
  });

  group('AuditFiltersViewModel', () {
    test('all five filters reach the request', () async {
      final repo = FakeSecurityRepository();
      final c = securityContainer(repo);
      await _load(c, auditListViewModelProvider);
      c
          .read(auditFiltersViewModelProvider.notifier)
          .apply(
            span: _days(1, 2),
            action: ' grade.publish ',
            userId: uuidB,
            entityType: 'Grade',
            ip: '::1',
          );
      await _load(c, auditListViewModelProvider);
      final query = repo.auditCalls.last.query;
      expect(query.action, 'grade.publish');
      expect(query.userId, uuidB);
      expect(query.entityType, 'Grade');
      expect(query.ip, '::1');
    });

    test(
      'an action with a space or a long entity type is refused locally',
      () async {
        final repo = FakeSecurityRepository();
        final c = securityContainer(repo);
        await _load(c, auditListViewModelProvider);
        c
            .read(auditFiltersViewModelProvider.notifier)
            .apply(action: 'a b', entityType: 'x' * 65);
        final errors = c.read(auditFiltersViewModelProvider).errors;
        expect(errors[FilterField.action], SecurityStrings.tokenChars);
        expect(errors[FilterField.entityType], SecurityStrings.tokenTooLong);
        expect(repo.auditCalls, hasLength(1));
      },
    );
  });

  group('AccessFiltersViewModel', () {
    test('the user id from the route is the first filter', () async {
      final repo = FakeSecurityRepository();
      final c = securityContainer(repo);
      await _load(c, accessReportViewModelProvider(uuidA));
      final call = repo.accessCalls.single;
      expect(call.query.userId, uuidA);
      expect(call.pageSize, accessReportPageSize);
      expect(call.page, 1);
    });

    test('apply and clear; clear also drops the route user', () async {
      final repo = FakeSecurityRepository();
      final c = securityContainer(repo);
      await _load(c, accessReportViewModelProvider(uuidA));
      final filters = c.read(accessFiltersViewModelProvider(uuidA).notifier);
      filters.apply(span: _days(1, 3), userId: uuidB);
      await _load(c, accessReportViewModelProvider(uuidA));
      expect(repo.accessCalls.last.query.userId, uuidB);
      expect(repo.accessCalls.last.query.span, _days(1, 3));
      filters.clear();
      await _load(c, accessReportViewModelProvider(uuidA));
      expect(repo.accessCalls.last.query.userId, isNull);
      expect(repo.accessCalls.last.query.span, isNull);
    });

    test('a bad user id is refused locally', () async {
      final repo = FakeSecurityRepository();
      final c = securityContainer(repo);
      await _load(c, accessReportViewModelProvider(null));
      c
          .read(accessFiltersViewModelProvider(null).notifier)
          .apply(userId: 'zzz');
      expect(
        c.read(accessFiltersViewModelProvider(null)).errors[FilterField.userId],
        SecurityStrings.badUserId,
      );
      expect(repo.accessCalls, hasLength(1));
    });

    test(
      'paging uses the page size of the access report and the cap',
      () async {
        final repo = FakeSecurityRepository()..forcedTotalCount = 50000;
        final c = securityContainer(repo);
        await _load(c, accessReportViewModelProvider(null));
        final list = c.read(accessReportViewModelProvider(null).notifier);
        await list.goToPage(1000);
        expect(repo.accessCalls.last.page, 1000);
        final calls = repo.accessCalls.length;
        await list.goToPage(1001);
        expect(repo.accessCalls, hasLength(calls));
        expect(
          c.read(accessFiltersViewModelProvider(null)).notice,
          SecurityStrings.depthExceeded,
        );
      },
    );

    test('an unknown user (404) is kept as a failure', () async {
      final repo = FakeSecurityRepository()
        ..accessFailure = const NotFoundFailure();
      final c = securityContainer(repo);
      await _load(c, accessReportViewModelProvider(uuidA));
      expect(
        c.read(accessReportViewModelProvider(uuidA)).error,
        isA<NotFoundFailure>(),
      );
    });
  });
}
