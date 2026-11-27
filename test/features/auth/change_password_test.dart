import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/features/auth/auth_providers.dart';
import 'package:frontend/features/auth/auth_strings.dart';
import 'package:frontend/features/auth/presentation/pages/change_password_page.dart';
import 'package:frontend/features/auth/presentation/viewmodels/change_password_view_model.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/support.dart';
import '../../core/ui/support.dart';
import '../../support/fakes.dart';
import '../../support/harness.dart';

void main() {
  final forcedUser = makeUser(global: {Role.student}, mustChange: true);
  final doneUser = makeUser(global: {Role.student});

  group('ChangePasswordViewModel', () {
    test('server field errors are mapped', () async {
      final h = Harness(
        initial: SessionSignedIn(forcedUser),
        handler: (_) => const Reply(
          400,
          '{"status":400,"errors":{"newPassword":["Too weak"],'
          '"currentPassword":["Wrong password"]}}',
        ),
      );
      addTearDown(h.dispose);
      final sub = h.container.listen(
        changePasswordViewModelProvider,
        (_, _) {},
      );
      addTearDown(sub.close);
      await h.container
          .read(changePasswordViewModelProvider.notifier)
          .submit(currentPassword: 'old', newPassword: 'new');
      final state = h.container.read(changePasswordViewModelProvider);
      expect(state.fieldErrors, {
        'newPassword': ['Too weak'],
        'currentPassword': ['Wrong password'],
      });
      expect(state.done, isFalse);
      expect(state.submitting, isFalse);
      // The session is untouched.
      expect(h.state, SessionSignedIn(forcedUser));
    });

    test('429 shows the rate-limit message', () async {
      final h = Harness(
        initial: SessionSignedIn(forcedUser),
        handler: (_) => const Reply(429),
      );
      addTearDown(h.dispose);
      final sub = h.container.listen(
        changePasswordViewModelProvider,
        (_, _) {},
      );
      addTearDown(sub.close);
      await h.container
          .read(changePasswordViewModelProvider.notifier)
          .submit(currentPassword: 'old', newPassword: 'new');
      expect(
        h.container.read(changePasswordViewModelProvider).errorMessage,
        'Too many attempts. Please wait a minute and try again.',
      );
    });

    test('success resets csrf and refreshes the session', () async {
      final h = Harness(
        initial: SessionSignedIn(forcedUser),
        handler: (r) => r.path == '/api/me'
            ? Reply(200, meJson(doneUser))
            : const Reply(204),
      );
      addTearDown(h.dispose);
      final sub = h.container.listen(
        changePasswordViewModelProvider,
        (_, _) {},
      );
      addTearDown(sub.close);
      await h.container
          .read(changePasswordViewModelProvider.notifier)
          .submit(currentPassword: 'old', newPassword: 'New-Password-1!');
      final state = h.container.read(changePasswordViewModelProvider);
      expect(state.done, isTrue);
      expect(state.wasForced, isTrue);
      expect(h.log, contains('reset'));
      expect(h.requests('POST', '/api/me/password'), hasLength(1));
      expect(h.requests('GET', '/api/me'), hasLength(1));
      expect(h.state, SessionSignedIn(doneUser));
    });

    test('a failed refresh after success is reported, not hidden', () async {
      final h = Harness(
        initial: SessionSignedIn(forcedUser),
        handler: (r) =>
            r.path == '/api/me' ? const Reply(500) : const Reply(204),
      );
      addTearDown(h.dispose);
      final sub = h.container.listen(
        changePasswordViewModelProvider,
        (_, _) {},
      );
      addTearDown(sub.close);
      await h.container
          .read(changePasswordViewModelProvider.notifier)
          .submit(currentPassword: 'old', newPassword: 'New-Password-1!');
      final state = h.container.read(changePasswordViewModelProvider);
      expect(state.done, isFalse);
      expect(state.errorMessage, AuthStrings.passwordChangedNoRefresh);
    });

    test('a second submit while one runs is ignored', () async {
      final h = Harness(
        initial: SessionSignedIn(forcedUser),
        handler: (r) => r.path == '/api/me'
            ? Reply(200, meJson(doneUser))
            : const Reply(204),
      );
      addTearDown(h.dispose);
      final sub = h.container.listen(
        changePasswordViewModelProvider,
        (_, _) {},
      );
      addTearDown(sub.close);
      final vm = h.container.read(changePasswordViewModelProvider.notifier);
      final a = vm.submit(
        currentPassword: 'old',
        newPassword: 'New-Password-1!',
      );
      final b = vm.submit(
        currentPassword: 'old',
        newPassword: 'New-Password-1!',
      );
      await Future.wait([a, b]);
      expect(h.requests('POST', '/api/me/password'), hasLength(1));
    });
  });

  group('ChangePasswordPage', () {
    Future<FakeSessionController> pump(
      WidgetTester tester, {
      required FakeSessionController session,
      FakeAuthRepository? repo,
      double width = 1000,
    }) async {
      setWindow(tester, width, 900);
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const ChangePasswordPage()),
          GoRoute(
            path: '/student/courses',
            builder: (_, _) => const Text('landing'),
          ),
          GoRoute(path: '/account', builder: (_, _) => const Text('account')),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionControllerProvider.overrideWith(() => session),
            if (repo != null) authRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return session;
    }

    testWidgets('the forced page has no navigation and a Sign out button', (
      tester,
    ) async {
      final session = FakeSessionController(SessionSignedIn(forcedUser));
      await pump(tester, session: session);
      expect(find.text(AuthStrings.forcedPasswordText), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(Drawer), findsNothing);
      expect(find.byTooltip('Account menu'), findsNothing);
      expect(find.text('My courses'), findsNothing);
      expect(find.text('Account'), findsNothing);
      await tester.tap(find.text('Sign out'));
      await tester.pump();
      expect(session.logouts, [null]);
    });

    testWidgets('the forced page has no menu on a narrow screen either', (
      tester,
    ) async {
      final session = FakeSessionController(SessionSignedIn(forcedUser));
      await pump(tester, session: session, width: 360);
      expect(find.byIcon(Icons.menu), findsNothing);
      expect(find.byType(Drawer), findsNothing);
    });

    testWidgets('the normal page shows the menu and the normal text', (
      tester,
    ) async {
      final session = FakeSessionController(SessionSignedIn(doneUser));
      await pump(tester, session: session);
      expect(find.text(AuthStrings.normalPasswordText), findsOneWidget);
      expect(find.byType(NavigationRail), findsOneWidget);
    });

    testWidgets('checks the fields on the client', (tester) async {
      final repo = FakeAuthRepository(
        onChangePassword: (_, _) async => const Ok<void>(null),
      );
      await pump(
        tester,
        session: FakeSessionController(SessionSignedIn(forcedUser)),
        repo: repo,
      );
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Temp-Password-1!');
      await tester.enterText(fields.at(1), 'Temp-Password-1!'); // same
      await tester.enterText(fields.at(2), 'Other-Password-1!'); // mismatch
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      await tester.pump();
      expect(find.text(AuthStrings.sameAsCurrent), findsOneWidget);
      expect(find.text(AuthStrings.confirmMismatch), findsOneWidget);

      await tester.enterText(fields.at(1), 'short');
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      await tester.pump();
      expect(find.text('At least 12 characters'), findsOneWidget);
    });

    testWidgets('server field errors show under the fields', (tester) async {
      final repo = FakeAuthRepository(
        onChangePassword: (_, _) async => const Err<void>(
          ValidationFailure({
            'currentPassword': ['Wrong password'],
          }),
        ),
      );
      await pump(
        tester,
        session: FakeSessionController(SessionSignedIn(forcedUser)),
        repo: repo,
      );
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Temp-Password-1!');
      await tester.enterText(fields.at(1), 'New-Password-123!');
      await tester.enterText(fields.at(2), 'New-Password-123!');
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      await tester.pumpAndSettle();
      expect(find.text('Wrong password'), findsOneWidget);
    });

    testWidgets('forced success refreshes the session and opens the landing '
        'page', (tester) async {
      final repo = FakeAuthRepository(
        onChangePassword: (_, _) async => const Ok<void>(null),
      );
      final session = FakeSessionController(
        SessionSignedIn(forcedUser),
        onRefresh: () => SessionSignedIn(doneUser),
      );
      await pump(tester, session: session, repo: repo);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Temp-Password-1!');
      await tester.enterText(fields.at(1), 'New-Password-123!');
      await tester.enterText(fields.at(2), 'New-Password-123!');
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      await tester.pumpAndSettle();
      expect(session.refreshes, 1);
      expect(find.text('landing'), findsOneWidget);
    });

    testWidgets('normal success shows a SnackBar', (tester) async {
      final repo = FakeAuthRepository(
        onChangePassword: (_, _) async => const Ok<void>(null),
      );
      final session = FakeSessionController(SessionSignedIn(doneUser));
      await pump(tester, session: session, repo: repo);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Old-Password-1!');
      await tester.enterText(fields.at(1), 'New-Password-123!');
      await tester.enterText(fields.at(2), 'New-Password-123!');
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text(AuthStrings.passwordChanged), findsOneWidget);
      expect(session.refreshes, 1);
    });
  });
}
