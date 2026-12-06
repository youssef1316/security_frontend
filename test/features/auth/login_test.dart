import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/widgets/widgets.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/failure_messages.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/features/auth/auth_providers.dart';
import 'package:frontend/features/auth/auth_strings.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:frontend/features/auth/presentation/pages/login_page.dart';
import 'package:frontend/features/auth/presentation/viewmodels/login_view_model.dart';
import 'package:frontend/features/director/presentation/viewmodels/course_department_provider.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/support.dart';
import '../../support/fakes.dart';
import '../../support/harness.dart';

void main() {
  final student = makeUser(global: {Role.student});

  group('login flow (FD3), real stack over a fake network', () {
    test(
      'csrf.reset() comes BEFORE the POST, setToken(response) after',
      () async {
        final h = Harness(
          initial: const SessionSignedOut(),
          handler: (r) => r.path == '/api/auth/login'
              ? Reply(200, loginJson(student, 'tok-123'))
              : const Reply(500),
        );
        addTearDown(h.dispose);
        final sub = h.container.listen(loginViewModelProvider, (_, _) {});
        addTearDown(sub.close);

        await h.container
            .read(loginViewModelProvider.notifier)
            .submit(email: 'user@example.com', password: 'pw');

        expect(h.log, [
          'reset',
          // The interceptor fetches a token while signed out...
          'GET /api/auth/csrf',
          'POST /api/auth/login',
          // ...and the token of the response replaces it. No second fetch.
          'setToken:tok-123',
        ]);
        final post = h.requests('POST', '/api/auth/login').single;
        expect(post.header('X-XSRF-TOKEN'), 'fetched-token');
        expect(post.body, contains('user@example.com'));
        expect(h.state, SessionSignedIn(student));
        expect(h.container.read(loginViewModelProvider).submitting, isFalse);
      },
    );

    test('the department of the login response is kept in the session, and '
        'the create course form sees it at once', () async {
      final director = makeUser(
        id: 'cd1',
        global: const {Role.courseDirector},
        departmentId: 'd1',
        departmentName: 'Computer Science',
      );
      final h = Harness(
        initial: const SessionSignedOut(),
        handler: (r) => r.path == '/api/auth/login'
            ? Reply(200, loginJson(director, 'tok'))
            : const Reply(500),
      );
      addTearDown(h.dispose);
      final sub = h.container.listen(loginViewModelProvider, (_, _) {});
      addTearDown(sub.close);
      expect(h.container.read(courseDepartmentProvider), isNull);

      await h.container
          .read(loginViewModelProvider.notifier)
          .submit(email: 'cd@example.com', password: 'pw');

      // No GET /api/me and no refresh: the login answer is enough.
      expect(h.requests('GET', '/api/me'), isEmpty);
      final state = h.state as SessionSignedIn;
      expect(state.user.departmentId, 'd1');
      expect(state.user.departmentName, 'Computer Science');
      expect(
        h.container.read(courseDepartmentProvider),
        const CourseDepartment(id: 'd1', name: 'Computer Science'),
      );
    });

    test('a login answer without a department leaves it empty', () async {
      final director = makeUser(global: const {Role.courseDirector});
      final h = Harness(
        initial: const SessionSignedOut(),
        handler: (r) => r.path == '/api/auth/login'
            ? Reply(200, loginJson(director, 'tok'))
            : const Reply(500),
      );
      addTearDown(h.dispose);
      final sub = h.container.listen(loginViewModelProvider, (_, _) {});
      addTearDown(sub.close);
      await h.container
          .read(loginViewModelProvider.notifier)
          .submit(email: 'cd@example.com', password: 'pw');
      final user = (h.state as SessionSignedIn).user;
      expect(user.departmentId, isNull);
      expect(user.departmentName, isNull);
      expect(h.container.read(courseDepartmentProvider), isNull);
    });

    test('401 shows the generic message and stays signed out', () async {
      final h = Harness(
        initial: const SessionSignedOut(),
        handler: (_) => const Reply(
          401,
          '{"status":401,"title":"Server text","detail":"Secret detail"}',
        ),
      );
      addTearDown(h.dispose);
      final sub = h.container.listen(loginViewModelProvider, (_, _) {});
      addTearDown(sub.close);
      await h.container
          .read(loginViewModelProvider.notifier)
          .submit(email: 'a@b.co', password: 'x');
      final state = h.container.read(loginViewModelProvider);
      expect(state.errorMessage, 'Invalid email or password.');
      expect(state.errorMessage, isNot(contains('Secret')));
      expect(state.submitting, isFalse);
      expect(h.state, const SessionSignedOut());
      expect(h.restart.generation, 0);
    });

    test(
      '429 shows the rate-limit message and blocks for Retry-After',
      () async {
        final h = Harness(
          initial: const SessionSignedOut(),
          handler: (_) => const Reply(429, '', {
            'retry-after': ['1'],
          }),
        );
        addTearDown(h.dispose);
        final sub = h.container.listen(loginViewModelProvider, (_, _) {});
        addTearDown(sub.close);
        final vm = h.container.read(loginViewModelProvider.notifier);
        await vm.submit(email: 'a@b.co', password: 'x');
        var state = h.container.read(loginViewModelProvider);
        expect(
          state.errorMessage,
          'Too many attempts. Please wait 1 second and try again.',
        );
        expect(state.blocked, isTrue);
        // A tap while blocked is ignored.
        await vm.submit(email: 'a@b.co', password: 'x');
        expect(h.requests('POST', '/api/auth/login'), hasLength(1));
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        state = h.container.read(loginViewModelProvider);
        expect(state.blocked, isFalse);
      },
    );

    test(
      '429 without a readable Retry-After uses the generic wait message',
      () async {
        final h = Harness(
          initial: const SessionSignedOut(),
          handler: (_) => const Reply(429),
        );
        addTearDown(h.dispose);
        final sub = h.container.listen(loginViewModelProvider, (_, _) {});
        addTearDown(sub.close);
        await h.container
            .read(loginViewModelProvider.notifier)
            .submit(email: 'a@b.co', password: 'x');
        final state = h.container.read(loginViewModelProvider);
        expect(state.errorMessage, rateLimitedMessage);
        expect(state.blocked, isFalse);
      },
    );

    test('a network error shows the network message', () async {
      final h = Harness(
        initial: const SessionSignedOut(),
        handler: (_) => throw StateError('offline'),
      );
      addTearDown(h.dispose);
      final sub = h.container.listen(loginViewModelProvider, (_, _) {});
      addTearDown(sub.close);
      await h.container
          .read(loginViewModelProvider.notifier)
          .submit(email: 'a@b.co', password: 'x');
      expect(
        h.container.read(loginViewModelProvider).errorMessage,
        networkMessage,
      );
    });

    test('a second tap while submitting is ignored', () async {
      final gate = Completer<void>();
      final h = Harness(
        initial: const SessionSignedOut(),
        handler: (r) async {
          if (r.path == '/api/auth/login') {
            await gate.future;
            return Reply(200, loginJson(student, 'tok'));
          }
          return const Reply(500);
        },
      );
      addTearDown(h.dispose);
      final sub = h.container.listen(loginViewModelProvider, (_, _) {});
      addTearDown(sub.close);
      final vm = h.container.read(loginViewModelProvider.notifier);
      final first = vm.submit(email: 'a@b.co', password: 'x');
      await settle();
      expect(h.container.read(loginViewModelProvider).submitting, isTrue);
      final second = vm.submit(email: 'a@b.co', password: 'x');
      await settle();
      gate.complete();
      await Future.wait([first, second]);
      expect(h.requests('POST', '/api/auth/login'), hasLength(1));
    });

    test('field errors for email or password are kept, others become the '
        'generic message', () async {
      final h = Harness(
        initial: const SessionSignedOut(),
        handler: (_) => const Reply(
          400,
          '{"status":400,"errors":{"email":["Email is required"]}}',
        ),
      );
      addTearDown(h.dispose);
      final sub = h.container.listen(loginViewModelProvider, (_, _) {});
      addTearDown(sub.close);
      await h.container
          .read(loginViewModelProvider.notifier)
          .submit(email: 'a@b.co', password: 'x');
      final state = h.container.read(loginViewModelProvider);
      expect(state.fieldErrors, {
        'email': ['Email is required'],
      });
    });
  });

  group('LoginPage', () {
    Future<FakeSessionController?> pumpLogin(
      WidgetTester tester, {
      SessionState state = const SessionSignedOut(),
      FakeAuthRepository? repo,
    }) async {
      final session = FakeSessionController(state);
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const LoginPage()),
          GoRoute(
            path: '/security-guidance',
            builder: (_, _) => const Text('guidance'),
          ),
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

    testWidgets('the password field has the safe settings', (tester) async {
      await pumpLogin(tester);
      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList();
      expect(fields, hasLength(2));
      final email = fields[0];
      final password = fields[1];
      expect(password.obscureText, isTrue);
      expect(password.autocorrect, isFalse);
      expect(password.enableSuggestions, isFalse);
      expect(password.autofillHints, [AutofillHints.password]);
      expect(email.autofillHints, [AutofillHints.email]);
      expect(find.byType(AutofillGroup), findsOneWidget);
      // The visibility toggle: hidden by default, shown on a tap, and the
      // safe settings stay the same while it is shown.
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      final shown = tester.widgetList<TextField>(find.byType(TextField)).last;
      expect(shown.obscureText, isFalse);
      expect(shown.autocorrect, isFalse);
      expect(shown.enableSuggestions, isFalse);
      expect(shown.autofillHints, [AutofillHints.password]);
      await tester.tap(find.byTooltip('Hide password'));
      await tester.pump();
      expect(
        tester.widgetList<TextField>(find.byType(TextField)).last.obscureText,
        isTrue,
      );
      // No "remember me".
      expect(find.textContaining('emember'), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      // A link to the guidance page.
      expect(find.text('Security guidance'), findsOneWidget);
    });

    testWidgets('shows the notice of the signed-out state', (tester) async {
      await pumpLogin(
        tester,
        state: const SessionSignedOut(notice: AuthStrings.idleNotice),
      );
      expect(find.text(AuthStrings.idleNotice), findsOneWidget);
      expect(find.byType(InlineNotice), findsOneWidget);
    });

    testWidgets('the form sits in the 440 wide sign-in panel', (tester) async {
      await pumpLogin(tester);
      expect(find.byType(AuthPanel), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));
      final panel = find.descendant(
        of: find.byType(AuthPanel),
        matching: find.byType(DecoratedBox),
      );
      expect(tester.getSize(panel.first).width, lessThanOrEqualTo(440));
    });

    testWidgets('validates before sending', (tester) async {
      final repo = FakeAuthRepository(onLogin: (_, _) async => Ok(student));
      await pumpLogin(tester, repo: repo);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pump();
      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
      expect(repo.logins, isEmpty);
    });

    testWidgets('Enter submits, the button is disabled while submitting, the '
        'generic error shows', (tester) async {
      final gate = Completer<Result<AppUser>>();
      final repo = FakeAuthRepository(onLogin: (_, _) => gate.future);
      await pumpLogin(tester, repo: repo);

      await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'secret-pw');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(repo.logins, ['user@example.com']);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      // Enter again while submitting: still one call.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(repo.logins, hasLength(1));

      gate.complete(const Err<AppUser>(UnauthenticatedFailure()));
      await tester.pump();
      await tester.pump();
      expect(find.text('Invalid email or password.'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      // The password is not echoed in any plain text (only in the field).
      expect(
        find.byWidgetPredicate((w) => w is Text && w.data == 'secret-pw'),
        findsNothing,
      );
    });
  });
}
