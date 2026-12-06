import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/network/api_paths.dart';
import 'package:frontend/core/ui/app_theme.dart';
import 'package:frontend/core/ui/widgets/status_chip.dart';
import 'package:frontend/features/admin/admin_routes.dart';
import 'package:frontend/features/security/domain/entities/report_queries.dart';
import 'package:frontend/features/security/domain/entities/report_span.dart';
import 'package:frontend/features/security/presentation/viewmodels/access_report_view_models.dart';
import 'package:frontend/features/security/presentation/viewmodels/incident_view_models.dart';
import 'package:frontend/features/security/security_links.dart';
import 'package:frontend/features/security/security_strings.dart';

import '../admin/admin_support.dart';
import 'security_support.dart';

const String _note = 'Viewing reports is recorded in the audit log.';

/// Every text of the screen, one string.
String _screenText(WidgetTester tester) => allTexts(tester).join('\n');

String _longEmail() => '${'x' * 120}@example.com';

void main() {
  group('Incidents page', () {
    testWidgets('shows the rows with readable type labels and the note', (
      tester,
    ) async {
      final repo = FakeSecurityRepository()
        ..incidentRows = [
          for (final t in IncidentType.values) incident(type: t),
          incident(type: null),
        ];
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/security/incidents');
      expect(find.text(_note), findsOneWidget);
      for (final label in [
        'Failed logins from one IP',
        'Failed logins for one email',
        'Account lockout',
        'Access denied',
        'Upload rejected',
        'Sessions from several IPs',
        'Unknown type',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // No raw type id is shown.
      final text = _screenText(tester);
      for (final type in IncidentType.values) {
        expect(find.text(type.apiName), findsNothing);
        if (type.apiName.contains('_')) {
          expect(text, isNot(contains(type.apiName)));
        }
      }
      expect(repo.incidentCalls.single.query.span, isNull);
    });

    testWidgets('the type filter lists the six types with readable labels', (
      tester,
    ) async {
      final app = SecurityApp();
      await app.pump(tester, '/admin/security/incidents');
      await tester.tap(find.byType(DropdownButtonFormField<IncidentType?>));
      await tester.pumpAndSettle();
      expect(find.text('All types'), findsWidgets);
      for (final type in IncidentType.values) {
        expect(find.text(incidentTypeLabel(type)), findsWidgets);
      }
      await tester.tap(find.text('Account lockout').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(app.repo.incidentCalls.last.query.type, IncidentType.lockout);
    });

    testWidgets('server text is shown literally, never as markup', (
      tester,
    ) async {
      final repo = FakeSecurityRepository()
        ..incidentRows = [
          incident(
            email: '<b>mallory</b>@example.com',
            detail: '<script>alert(1)</script> https://evil.example/x',
          ),
        ];
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/security/incidents');
      expect(find.text('<b>mallory</b>@example.com'), findsOneWidget);
      expect(
        find.text('<script>alert(1)</script> https://evil.example/x'),
        findsOneWidget,
      );
    });

    testWidgets(
      'a bad ip shows an error under the field and sends no request',
      (tester) async {
        final app = SecurityApp();
        await app.pump(tester, '/admin/security/incidents');
        await tester.enterText(
          find.widgetWithText(TextField, 'IP address'),
          '999.1.1.1',
        );
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();
        expect(find.text(SecurityStrings.badIp), findsOneWidget);
        expect(app.repo.incidentCalls, hasLength(1));
        await tester.enterText(
          find.widgetWithText(TextField, 'IP address'),
          ' 10.0.0.1 ',
        );
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();
        expect(find.text(SecurityStrings.badIp), findsNothing);
        expect(app.repo.incidentCalls.last.query.ip, '10.0.0.1');
      },
    );

    testWidgets('a picked range is sent inclusive: to is the day after', (
      tester,
    ) async {
      final app = SecurityApp();
      await app.pump(tester, '/admin/security/incidents');
      final start = DateTime.now().subtract(const Duration(days: 12));
      final end = DateTime.now().subtract(const Duration(days: 6));
      String us(DateTime d) =>
          '${d.month.toString().padLeft(2, '0')}/'
          '${d.day.toString().padLeft(2, '0')}/${d.year}';
      await tester.tap(find.byIcon(Icons.date_range));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Start Date'),
        us(start),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'End Date'),
        us(end),
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      final span = app.repo.incidentCalls.last.query.span!;
      expect(span.from, DateTime.utc(start.year, start.month, start.day));
      expect(span.toExclusive, DateTime.utc(end.year, end.month, end.day + 1));
      // Clear forgets the range.
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(app.repo.incidentCalls.last.query.span, isNull);
    });

    testWidgets('a range of more than 90 days shows an error and sends no '
        'request', (tester) async {
      final app = SecurityApp();
      await app.pump(tester, '/admin/security/incidents');
      final start = DateTime.now().subtract(const Duration(days: 150));
      final end = DateTime.now().subtract(const Duration(days: 20));
      String us(DateTime d) =>
          '${d.month.toString().padLeft(2, '0')}/'
          '${d.day.toString().padLeft(2, '0')}/${d.year}';
      await tester.tap(find.byIcon(Icons.date_range));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Start Date'),
        us(start),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'End Date'),
        us(end),
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.textContaining('at most 90 days'), findsOneWidget);
      expect(app.repo.incidentCalls, hasLength(1));
    });

    testWidgets('a bad user id shows an error; Clear resets the form', (
      tester,
    ) async {
      final app = SecurityApp();
      await app.pump(tester, '/admin/security/incidents');
      await tester.enterText(find.widgetWithText(TextField, 'User ID'), 'nope');
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.text(SecurityStrings.badUserId), findsOneWidget);
      expect(app.repo.incidentCalls, hasLength(1));
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(find.text(SecurityStrings.badUserId), findsNothing);
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'User ID'))
            .controller!
            .text,
        isEmpty,
      );
      expect(app.repo.incidentCalls, hasLength(2));
    });

    testWidgets('a server 400 puts fixed texts under the fields', (
      tester,
    ) async {
      final repo = FakeSecurityRepository()
        ..incidentFailure = const ValidationFailure({
          'from': ['server words'],
        });
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/security/incidents');
      expect(find.text(SecurityStrings.serverRange), findsOneWidget);
      expect(find.text('server words'), findsNothing);
    });

    testWidgets('the paging bar goes to the next page', (tester) async {
      final repo = FakeSecurityRepository()
        ..incidentRows = List.generate(45, (i) => incident(email: 'u$i@e.com'));
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/security/incidents');
      await tapVisible(tester, find.byTooltip('Next page'));
      expect(repo.incidentCalls.last.page, 2);
    });

    testWidgets('past 10 000 rows shows the fixed message', (tester) async {
      final repo = FakeSecurityRepository()
        ..incidentRows = [incident()]
        ..forcedTotalCount = 20000;
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/security/incidents');
      final calls = repo.incidentCalls.length;
      await app
          .container(tester)
          .read(incidentListViewModelProvider.notifier)
          .goToPage(501);
      await tester.pumpAndSettle();
      expect(repo.incidentCalls, hasLength(calls));
      expect(
        find.text('Narrow the date range or filters to see older rows.'),
        findsOneWidget,
      );
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow and long values', (
        tester,
      ) async {
        final repo = FakeSecurityRepository()
          ..incidentRows = [
            incident(
              email: _longEmail(),
              detail: 'd' * 300,
              correlationId: 'c' * 100,
              ip: '2001:db8:aaaa:bbbb:cccc:dddd:eeee:ffff',
            ),
          ];
        final app = SecurityApp(repo: repo);
        await app.pump(
          tester,
          '/admin/security/incidents',
          width: width,
          height: 900,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Apply'), findsOneWidget);
      });
    }

    testWidgets('an empty list says so', (tester) async {
      final app = SecurityApp();
      await app.pump(tester, '/admin/security/incidents');
      expect(find.text(SecurityStrings.noIncidents), findsOneWidget);
    });

    testWidgets('a failure shows a fixed message with a retry', (tester) async {
      final repo = FakeSecurityRepository()
        ..incidentFailure = const NetworkFailure();
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/security/incidents');
      expect(find.textContaining('Cannot reach the server'), findsOneWidget);
      repo.incidentFailure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text(SecurityStrings.noIncidents), findsOneWidget);
    });
  });

  group('Login attempts page', () {
    testWidgets('shows the result as a chip with words', (tester) async {
      final repo = FakeSecurityRepository()
        ..loginRows = [
          loginAttempt(1, succeeded: true),
          loginAttempt(2, reason: '<i>locked</i>'),
        ];
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/security/login-attempts');
      expect(find.text(_note), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(StatusChip),
          matching: find.text('Success'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(StatusChip),
          matching: find.text('Failed'),
        ),
        findsOneWidget,
      );
      expect(find.text('<i>locked</i>'), findsOneWidget);
    });

    testWidgets('filters reach the request', (tester) async {
      final app = SecurityApp();
      await app.pump(tester, '/admin/security/login-attempts');
      await tester.enterText(
        find.widgetWithText(TextField, 'Email contains'),
        '  bob ',
      );
      await tester.tap(find.byType(DropdownButtonFormField<LoginOutcome?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Failure').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      final query = app.repo.loginCalls.last.query;
      expect(query.email, 'bob');
      expect(query.outcome, LoginOutcome.failure);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow', (tester) async {
        final repo = FakeSecurityRepository()
          ..loginRows = [
            loginAttempt(1, email: _longEmail(), reason: 'r' * 200),
            loginAttempt(2, succeeded: true),
          ];
        final app = SecurityApp(repo: repo);
        await app.pump(
          tester,
          '/admin/security/login-attempts',
          width: width,
          height: 900,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Audit log page', () {
    testWidgets('the details dialog shows JSON as plain text', (tester) async {
      final repo = FakeSecurityRepository()
        ..auditRows = [
          auditEntry(
            1,
            oldValues: {'fullName': 'Old'},
            newValues: {
              'fullName': '<script>alert(1)</script>',
              'link': 'https://evil.example',
            },
          ),
        ];
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/security/audit-logs');
      expect(find.text(_note), findsOneWidget);
      await tester.tap(find.text('user.update'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.textContaining('"fullName": "<script>alert(1)</script>"'),
        findsOneWidget,
      );
      expect(find.textContaining('"fullName": "Old"'), findsOneWidget);
      // Pretty printed with two spaces, in SelectableText.
      expect(find.byType(SelectableText), findsWidgets);
      final dialogSelectable = tester.widgetList<SelectableText>(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(SelectableText),
        ),
      );
      expect(
        dialogSelectable.any(
          (s) =>
              (s.data ?? '').contains('\n  "fullName"') &&
              s.style?.fontFamily == monoFontFamily,
        ),
        isTrue,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('a grade.publish row with no values says so and has no marks', (
      tester,
    ) async {
      final repo = FakeSecurityRepository()
        ..auditRows = [auditEntry(7, action: 'grade.publish')];
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/security/audit-logs');
      expect(find.text('grade.publish'), findsOneWidget);
      await tapVisible(tester, find.text('Details'));
      expect(find.text('No values recorded.'), findsOneWidget);
      expect(find.text('Old values'), findsNothing);
      final dialog = allTexts(tester).join('\n').toLowerCase();
      for (final word in ['mark', 'feedback', 'score']) {
        // The action name is allowed to say grade. No value is shown.
        expect(dialog, isNot(contains(word)));
      }
      expect(find.textContaining('{'), findsNothing);
    });

    testWidgets('only one side recorded: the other side says so', (
      tester,
    ) async {
      final repo = FakeSecurityRepository()
        ..auditRows = [
          auditEntry(3, newValues: {'isActive': false}),
        ];
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/security/audit-logs');
      await tapVisible(tester, find.text('Details'));
      expect(find.text('No values recorded.'), findsOneWidget);
      expect(find.textContaining('"isActive": false'), findsOneWidget);
    });

    testWidgets('filters reach the request; a bad action is refused locally', (
      tester,
    ) async {
      final app = SecurityApp();
      await app.pump(tester, '/admin/security/audit-logs');
      await tester.enterText(find.widgetWithText(TextField, 'Action'), 'a b');
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.text(SecurityStrings.tokenChars), findsOneWidget);
      expect(app.repo.auditCalls, hasLength(1));
      await tester.enterText(
        find.widgetWithText(TextField, 'Action'),
        'grade.publish',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Entity type'),
        'Grade',
      );
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(app.repo.auditCalls.last.query.action, 'grade.publish');
      expect(app.repo.auditCalls.last.query.entityType, 'Grade');
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow, dialog included', (
        tester,
      ) async {
        final repo = FakeSecurityRepository()
          ..auditRows = [
            auditEntry(
              1,
              userEmail: _longEmail(),
              action: 'a' * 60,
              oldValues: {'k': 'v' * 300},
              newValues: {
                'nested': {'list': List.generate(30, (i) => 'item $i')},
              },
            ),
          ];
        final app = SecurityApp(repo: repo);
        await app.pump(
          tester,
          '/admin/security/audit-logs',
          width: width,
          height: 900,
        );
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.text('Details'));
        expect(tester.takeException(), isNull);
        expect(find.byType(AlertDialog), findsOneWidget);
      });
    }
  });

  group('Access report page', () {
    testWidgets('shows one section per user with every part', (tester) async {
      final repo = FakeSecurityRepository()
        ..accessRows = [
          accessUser(),
          accessUser(id: uuidB, email: 'dan@example.com', name: 'Dan'),
        ];
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/reports/access');
      expect(find.text(_note), findsOneWidget);
      expect(find.text('carol@example.com'), findsOneWidget);
      expect(find.text('Carol Ng'), findsOneWidget);
      expect(find.text('dan@example.com'), findsOneWidget);
      expect(find.text('Lecturer'), findsWidgets);
      expect(find.text('Unknown role'), findsWidgets);
      expect(find.textContaining('CS101, 2026/27, Autumn'), findsWidgets);
      expect(find.textContaining('Assigned by boss@example.com'), findsWidgets);
      expect(find.text('Access denied: 2'), findsWidgets);
      expect(
        find.text('2 sessions in this period (newest 1 shown)'),
        findsWidgets,
      );
      expect(find.text('4 succeeded, 1 failed (newest 1 shown)'), findsWidgets);
      expect(
        find.text('3 actions in this period (newest 1 shown)'),
        findsWidgets,
      );
      expect(find.textContaining('grade.publish'), findsWidgets);
      expect(repo.accessCalls.single.pageSize, 10);
    });

    testWidgets('the exact total is shown next to the newest rows', (
      tester,
    ) async {
      final repo = FakeSecurityRepository()
        ..accessRows = [accessUser(actions: 120)];
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/reports/access');
      expect(
        find.text('120 actions in this period (newest 1 shown)'),
        findsOneWidget,
      );
    });

    testWidgets('?userId= from the route pre-fills the filter', (tester) async {
      final repo = FakeSecurityRepository()..accessRows = [accessUser()];
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/reports/access?userId=$uuidA');
      final field = tester.widget<TextField>(
        find.widgetWithText(TextField, 'User ID'),
      );
      expect(field.controller!.text, uuidA);
      expect(repo.accessCalls.single.query.userId, uuidA);
    });

    testWidgets('an invalid ?userId= is ignored', (tester) async {
      final repo = FakeSecurityRepository()..accessRows = [accessUser()];
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/reports/access?userId=%3Cscript%3E');
      final field = tester.widget<TextField>(
        find.widgetWithText(TextField, 'User ID'),
      );
      expect(field.controller!.text, isEmpty);
      expect(repo.accessCalls.single.query.userId, isNull);
      expect(find.text(SecurityStrings.badUserId), findsNothing);
    });

    testWidgets('the CSV button sends the exact path of the whole report', (
      tester,
    ) async {
      final app = SecurityApp(
        repo: FakeSecurityRepository()..accessRows = [accessUser()],
      );
      await app.pump(tester, '/admin/reports/access');
      await tapVisible(tester, find.text('Download CSV'));
      expect(app.downloads, ['/api/admin/reports/access.csv']);
    });

    testWidgets('the CSV button uses the same window and user as the table', (
      tester,
    ) async {
      final app = SecurityApp(
        repo: FakeSecurityRepository()..accessRows = [accessUser()],
      );
      await app.pump(tester, '/admin/reports/access?userId=$uuidA');
      final span = ReportSpan.ofDays(
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 7),
      );
      app
          .container(tester)
          .read(accessFiltersViewModelProvider(uuidA).notifier)
          .apply(span: span, userId: uuidA);
      await tester.pumpAndSettle();
      final tableQuery = app.repo.accessCalls.last.query;
      expect(tableQuery.span, span);
      await tapVisible(tester, find.text('Download CSV'));
      expect(
        app.downloads.single,
        '/api/admin/reports/access.csv'
        '?from=2026-11-01T00%3A00%3A00.000Z'
        '&to=2026-11-08T00%3A00%3A00.000Z'
        '&userId=$uuidA',
      );
      expect(
        app.downloads.single,
        ApiPaths.accessReportCsv(
          from: tableQuery.span!.from,
          to: tableQuery.span!.toExclusive,
          userId: tableQuery.userId,
        ),
      );
      final uri = Uri.parse(app.downloads.single);
      expect(uri.path, '/api/admin/reports/access.csv');
      expect(uri.queryParameters.keys.toSet(), {'from', 'to', 'userId'});
    });

    testWidgets('the CSV note explains the 50 000 line limit', (tester) async {
      final app = SecurityApp();
      await app.pump(tester, '/admin/reports/access');
      expect(find.textContaining('50 000 lines'), findsOneWidget);
      expect(find.textContaining('cannot read the error'), findsOneWidget);
    });

    testWidgets('an unknown user id (404) shows a fixed message', (
      tester,
    ) async {
      final repo = FakeSecurityRepository()
        ..accessFailure = const NotFoundFailure();
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/reports/access?userId=$uuidA');
      expect(find.text(SecurityStrings.userNotFound), findsOneWidget);
    });

    testWidgets('server text in the report is plain text', (tester) async {
      final repo = FakeSecurityRepository()
        ..accessRows = [
          accessUser(email: '<b>evil</b>@example.com', name: '<i>Evil</i>'),
        ];
      final app = SecurityApp(repo: repo);
      await app.pump(tester, '/admin/reports/access');
      expect(find.text('<b>evil</b>@example.com'), findsOneWidget);
      expect(find.text('<i>Evil</i>'), findsOneWidget);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow and long values', (
        tester,
      ) async {
        final repo = FakeSecurityRepository()
          ..accessRows = [
            accessUser(email: _longEmail(), name: 'N' * 150),
            accessUser(id: uuidB, email: 'dan@example.com'),
          ]
          ..forcedTotalCount = 25;
        final app = SecurityApp(repo: repo);
        await app.pump(
          tester,
          '/admin/reports/access',
          width: width,
          height: 900,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Download CSV'), findsOneWidget);
      });
    }
  });

  group('User detail link', () {
    testWidgets('View access report opens the report for that user', (
      tester,
    ) async {
      final admin = AdminApp();
      admin.repo.users = [adminUser(uuidA, email: 'carol@example.com')];
      final app = SecurityApp(
        repo: FakeSecurityRepository()..accessRows = [accessUser()],
      );
      await app.pump(
        tester,
        '/admin/users/$uuidA',
        extraRoutes: adminRoutes,
        extra: admin.overrides.skip(1).toList(),
      );
      await tapVisible(tester, find.text('View access report'));
      expect(app.location, '/admin/reports/access?userId=$uuidA');
      expect(app.repo.accessCalls.single.query.userId, uuidA);
    });

    test('the link is built with Uri and the id is encoded', () {
      expect(accessReportLinkFor(uuidA), '/admin/reports/access?userId=$uuidA');
      expect(
        accessReportLinkFor('a&b=c d'),
        '/admin/reports/access?userId=a%26b%3Dc+d',
      );
    });

    test('route user ids: only a UUID is accepted', () {
      expect(validRouteUserId(uuidA), uuidA);
      expect(validRouteUserId(' $uuidA '), uuidA);
      expect(validRouteUserId('abc'), isNull);
      expect(validRouteUserId(''), isNull);
      expect(validRouteUserId(null), isNull);
    });
  });
}
