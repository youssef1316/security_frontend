// Login -> landing page -> sign out, against the dev backend.
//
// Credentials come from --dart-define at run time and are never written in
// code. Use a demo account that has already changed its temporary password.
// Run command: see README.md ("Integration test").
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/auth/auth_strings.dart';
import 'package:frontend/main.dart' as app;
import 'package:integration_test/integration_test.dart';

const String _email = String.fromEnvironment('IT_EMAIL');
const String _password = String.fromEnvironment('IT_PASSWORD');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final missing = _email.isEmpty || _password.isEmpty;

  testWidgets('login, landing page, sign out', (tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // The login page.
    expect(find.text(AuthStrings.signInTitle), findsWidgets);
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), _email);
    await tester.enterText(fields.at(1), _password);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));

    // The landing page of the account's role: the user menu is visible.
    await _pumpUntil(tester, find.byTooltip('Account menu'));
    expect(find.byTooltip('Account menu'), findsOneWidget);

    // Sign out.
    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AuthStrings.signOut));
    await _pumpUntil(tester, find.widgetWithText(FilledButton, 'Sign in'));

    // The login page is back, and a plain sign-out shows no notice.
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    expect(find.byTooltip('Account menu'), findsNothing);
    expect(find.text(AuthStrings.sessionEndedNotice), findsNothing);
    expect(find.text(AuthStrings.otherAccountNotice), findsNothing);
    expect(find.text(AuthStrings.idleNotice), findsNothing);
  }, skip: missing);

  if (missing) {
    // ignore: avoid_print
    print(
      'SKIPPED: pass --dart-define=IT_EMAIL=<demo-email> and '
      '--dart-define=IT_PASSWORD=<demo-password> (see README.md).',
    );
  }
}

/// Pumps until [finder] matches, or fails after [timeout]. A fixed delay would
/// be flaky because the real backend sets the speed.
Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
  }
  fail('Timed out waiting for $finder');
}
