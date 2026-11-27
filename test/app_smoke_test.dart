import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/app.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/routing/app_router.dart';
import 'package:frontend/core/routing/routes.dart';
import 'package:frontend/features/auth/auth_strings.dart';
import 'package:go_router/go_router.dart';

import 'core/network/support.dart';
import 'core/ui/support.dart';
import 'support/harness.dart';

/// The whole app (root, scope, router, pages) over a fake network.
Future<Harness> startApp(
  WidgetTester tester, {
  required Reply Function(Recorded) handler,
  Size size = const Size(1000, 800),
}) async {
  setWindow(tester, size.width, size.height);
  final h = Harness(handler: handler, start: false);
  addTearDown(h.dispose);
  await tester.pumpWidget(
    AppRoot(restart: h.restart, overrides: h.overrideNetwork()),
  );
  await tester.pump();
  return h;
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(App)));

Reply Function(Recorded) apiFor({
  Reply me = const Reply(401),
  Reply? login,
  Reply logout = const Reply(204),
  Reply? sessions,
}) => (r) {
  switch (r.path) {
    case '/api/me':
      return me;
    case '/api/auth/login':
      return login ?? const Reply(401);
    case '/api/auth/logout':
      return logout;
    case '/api/me/sessions':
      return sessions ?? const Reply(200, '[]');
  }
  return const Reply(404);
};

void main() {
  final student = makeUser(fullName: 'Sam Student');

  testWidgets('boot: the splash shows, then the login page (no notice)', (
    tester,
  ) async {
    await startApp(tester, handler: apiFor());
    expect(find.text('Loading SecureLearn…'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsWidgets);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text(AuthStrings.sessionEndedNotice), findsNothing);
  });

  testWidgets('boot: a signed-in user goes to the landing page', (
    tester,
  ) async {
    await startApp(tester, handler: apiFor(me: Reply(200, meJson(student))));
    await tester.pumpAndSettle();
    expect(find.text('Latest announcements'), findsOneWidget);
    expect(find.text('My courses'), findsWidgets);
    expect(find.text('Loading SecureLearn…'), findsNothing);
  });

  testWidgets('boot: an unreachable server shows Retry, not the login page', (
    tester,
  ) async {
    var online = false;
    await startApp(
      tester,
      handler: (r) =>
          online ? Reply(200, meJson(student)) : throw StateError('offline'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cannot reach the server'), findsOneWidget);
    expect(find.text('Sign in'), findsNothing);
    online = true;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Latest announcements'), findsOneWidget);
  });

  testWidgets('login, then sign out: memory is cleared and the app restarts', (
    tester,
  ) async {
    final h = await startApp(
      tester,
      handler: apiFor(login: Reply(200, loginJson(student, 'tok'))),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'sam@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Latest announcements'), findsOneWidget);
    expect(h.log, containsAllInOrder(['reset', 'POST /api/auth/login']));
    expect(h.restart.generation, 0);

    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    expect(find.text('Sam Student'), findsWidgets);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(h.restart.generation, 1);
    expect(h.requests('POST', '/api/auth/logout'), hasLength(1));
    // Back at the login form, no notice, nothing of the user left.
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text(AuthStrings.sessionEndedNotice), findsNothing);
    expect(find.text('Sam Student'), findsNothing);
    expect(find.text('Latest announcements'), findsNothing);
    // The new scope made no `GET /api/me`: it started signed out.
    expect(h.requests('GET', '/api/me'), hasLength(1));
    final session = containerOf(tester).read(sessionControllerProvider);
    expect(session, const SessionSignedOut());
  });

  testWidgets('a 401 from any call restarts at the login page with the '
      'notice', (tester) async {
    final h = await startApp(
      tester,
      handler: apiFor(
        me: Reply(200, meJson(student)),
        sessions: const Reply(401),
      ),
    );
    await tester.pumpAndSettle();
    containerOf(tester).read(appRouterProvider).go(Routes.account);
    await tester.pumpAndSettle();
    expect(h.restart.generation, 1);
    expect(find.text(AuthStrings.sessionEndedNotice), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });

  testWidgets('a user who must change the password sees only that page', (
    tester,
  ) async {
    final forced = makeUser(mustChange: true);
    await startApp(tester, handler: apiFor(me: Reply(200, meJson(forced))));
    await tester.pumpAndSettle();
    expect(find.text(AuthStrings.forcedPasswordText), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    final router = containerOf(tester).read(appRouterProvider);
    router.go(Routes.myCourses);
    await tester.pumpAndSettle();
    expect(find.text(AuthStrings.forcedPasswordText), findsOneWidget);
    router.go(Routes.guidance);
    await tester.pumpAndSettle();
    expect(find.text('Security guidance'), findsWidgets);
    expect(find.text('Use a password manager'), findsOneWidget);
  });

  testWidgets('a wrong-role route shows /403, an unknown one shows 404', (
    tester,
  ) async {
    await startApp(tester, handler: apiFor(me: Reply(200, meJson(student))));
    await tester.pumpAndSettle();
    final router = containerOf(tester).read(appRouterProvider);
    router.go('/admin/users');
    await tester.pumpAndSettle();
    expect(
      find.text('You do not have permission to open this page.'),
      findsOneWidget,
    );
    router.go('/students-admin/offerings');
    await tester.pumpAndSettle();
    expect(
      find.text('You do not have permission to open this page.'),
      findsOneWidget,
    );
    router.go('/definitely-not-a-route');
    await tester.pumpAndSettle();
    expect(find.text('This page does not exist.'), findsOneWidget);
  });

  testWidgets('the public guidance page works signed out', (tester) async {
    await startApp(tester, handler: apiFor());
    await tester.pumpAndSettle();
    containerOf(tester).read(appRouterProvider).go(Routes.guidance);
    await tester.pumpAndSettle();
    expect(find.text('Never reuse passwords'), findsOneWidget);
    expect(find.text('Report incidents'), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    await tester.tap(find.text('Back to sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
  });

  testWidgets('every route of APP_FLOW 6.3 is registered', (tester) async {
    await startApp(tester, handler: apiFor(me: Reply(200, meJson(student))));
    await tester.pumpAndSettle();
    final router = containerOf(tester).read(appRouterProvider);
    final paths = <String>{};
    void walk(List<RouteBase> routes, String prefix) {
      for (final route in routes) {
        if (route is GoRoute) {
          final full = route.path.startsWith('/')
              ? route.path
              : '$prefix/${route.path}';
          paths.add(full);
          walk(route.routes, full);
        }
      }
    }

    walk(router.configuration.routes, '');
    expect(paths, Routes.patterns.toSet());
  });

  testWidgets('multi-role: the user lands on the highest role', (tester) async {
    final multi = makeUser(global: {Role.student, Role.lecturer});
    await startApp(tester, handler: apiFor(me: Reply(200, meJson(multi))));
    await tester.pumpAndSettle();
    expect(find.text('Teaching offerings'), findsWidgets);
    // F6 swapped the placeholder for the real teaching page.
    expect(find.text('This page is built in phase F6.'), findsNothing);
  });
}
