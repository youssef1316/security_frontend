import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/utils/date_format.dart';
import 'package:frontend/features/account/account_providers.dart';
import 'package:frontend/features/account/domain/entities/user_session.dart';
import 'package:frontend/features/account/presentation/pages/account_page.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/support.dart';
import '../../support/fakes.dart';
import '../../support/harness.dart';

UserSession _session(
  String id, {
  bool current = false,
  String? agent,
  String? ip = '10.0.0.1',
}) => UserSession(
  id: id,
  ipAddress: ip,
  userAgent: agent ?? 'Browser $id',
  createdAt: DateTime.utc(2026, 11, 1, 8),
  lastSeenAt: DateTime.utc(2026, 11, 20, 9, 30),
  expiresAt: DateTime.utc(2026, 11, 21, 9, 30),
  isCurrent: current,
);

void main() {
  final user = makeUser(
    fullName: 'Ada Lovelace',
    email: 'ada@example.com',
    global: {Role.lecturer, Role.student},
  );

  Future<FakeSessionController> pump(
    WidgetTester tester,
    FakeAccountRepository repo,
  ) async {
    setWindow(tester, 2400, 1000);
    final session = FakeSessionController(SessionSignedIn(user));
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AccountPage()),
        GoRoute(
          path: '/change-password',
          builder: (_, _) => const Text('change password page'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(() => session),
          accountRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return session;
  }

  // The table scrolls sideways: bring the button into view first.
  Future<void> tapRevoke(WidgetTester tester, int index) async {
    final button = find.widgetWithText(TextButton, 'Revoke').at(index);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the profile, the sessions and "This device"', (
    tester,
  ) async {
    final repo = FakeAccountRepository([
      _session('s1', current: true, agent: '<b>Firefox</b>'),
      _session('s2'),
    ]);
    await pump(tester, repo);
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('ada@example.com'), findsOneWidget);
    expect(find.text('Lecturer'), findsWidgets);
    expect(find.text('Student'), findsWidgets);
    // User agent is plain text, never markup.
    expect(find.text('<b>Firefox</b>'), findsOneWidget);
    expect(find.text('Browser s2'), findsOneWidget);
    expect(find.text('This device'), findsOneWidget);
    expect(
      find.text(formatDateTime(DateTime.utc(2026, 11, 20, 9, 30))),
      findsNWidgets(2),
    );
    expect(find.text('Revoke'), findsNWidgets(2));
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();
    expect(find.text('change password page'), findsOneWidget);
  });

  testWidgets('revoking the current session runs the logout flow', (
    tester,
  ) async {
    final repo = FakeAccountRepository([
      _session('s1', current: true),
      _session('s2'),
    ]);
    final session = await pump(tester, repo);
    await tapRevoke(tester, 0);
    expect(find.text('Sign out of this device?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(session.logouts, [null]);
    // The logout flow revokes it, so there is no separate DELETE.
    expect(repo.revoked, isEmpty);
  });

  testWidgets('cancelling the dialog does nothing', (tester) async {
    final repo = FakeAccountRepository([
      _session('s1', current: true),
      _session('s2'),
    ]);
    final session = await pump(tester, repo);
    await tapRevoke(tester, 1);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.revoked, isEmpty);
    expect(session.logouts, isEmpty);
  });

  testWidgets('revoking another session asks first, then reloads the list', (
    tester,
  ) async {
    final repo = FakeAccountRepository([
      _session('s1', current: true),
      _session('s2'),
    ]);
    final session = await pump(tester, repo);
    await tapRevoke(tester, 1);
    expect(find.text('Revoke this session?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Revoke'));
    await tester.pumpAndSettle();
    expect(repo.revoked, ['s2']);
    expect(session.logouts, isEmpty);
    expect(find.text('Browser s2'), findsNothing);
    expect(find.text('Browser s1'), findsOneWidget);
  });

  testWidgets('a 404 on revoke shows the not-found message and reloads', (
    tester,
  ) async {
    final repo = FakeAccountRepository([
      _session('s1', current: true),
      _session('s2'),
    ])..revokeResult = const Err<void>(NotFoundFailure());
    await pump(tester, repo);
    await tapRevoke(tester, 1);
    await tester.tap(find.widgetWithText(FilledButton, 'Revoke'));
    await tester.pumpAndSettle();
    expect(
      find.text('This item was not found or you do not have access to it.'),
      findsOneWidget,
    );
  });

  testWidgets('an empty list shows a text', (tester) async {
    await pump(tester, FakeAccountRepository([]));
    expect(find.text('No active sessions.'), findsOneWidget);
  });
}
