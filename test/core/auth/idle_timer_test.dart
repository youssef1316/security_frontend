import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/idle_timer.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/auth/auth_strings.dart';

import '../../core/network/support.dart';
import '../../support/fakes.dart';
import '../../support/harness.dart';

const _warning = Duration(milliseconds: 500);
const _timeout = Duration(milliseconds: 1000);

void main() {
  final user = makeUser();

  Future<({FakeSessionController session, ScriptedAdapter adapter})> pump(
    WidgetTester tester, {
    SessionState? state,
  }) async {
    final session = FakeSessionController(state ?? SessionSignedIn(user));
    final adapter = ScriptedAdapter((_) => const Reply(204));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(() => session),
          dioProvider.overrideWith(
            (ref) => buildBareDio(baseUrl: '', adapter: adapter),
          ),
        ],
        child: const MaterialApp(
          home: IdleTimer(
            warning: _warning,
            timeout: _timeout,
            child: Scaffold(body: Center(child: Text('page'))),
          ),
        ),
      ),
    );
    return (session: session, adapter: adapter);
  }

  const ms = _ms;

  testWidgets('warns, then signs out with the idle notice', (tester) async {
    final (:session, :adapter) = await pump(tester);
    await tester.pump(ms(450));
    expect(find.text(AuthStrings.idleWarning), findsNothing);

    await tester.pump(ms(100));
    await tester.pump();
    expect(find.text(AuthStrings.idleWarning), findsOneWidget);
    expect(find.text('Stay signed in'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(session.logouts, isEmpty);

    await tester.pump(ms(500));
    await tester.pumpAndSettle();
    expect(session.logouts, [AuthStrings.idleNotice]);
    expect(find.text(AuthStrings.idleWarning), findsNothing);
    expect(adapter.requests, isEmpty);
  });

  testWidgets('pointer input resets the timer', (tester) async {
    final (:session, :adapter) = await pump(tester);
    await tester.pump(ms(400));
    await tester.tapAt(const Offset(20, 20));
    await tester.pump(ms(400));
    expect(find.text(AuthStrings.idleWarning), findsNothing);
    await tester.pump(ms(200));
    await tester.pump();
    expect(find.text(AuthStrings.idleWarning), findsOneWidget);
    await tester.pump(ms(1000));
    await tester.pumpAndSettle();
    expect(session.logouts, hasLength(1));
  });

  testWidgets('key input resets the timer', (tester) async {
    await pump(tester);
    await tester.pump(ms(400));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pump(ms(400));
    expect(find.text(AuthStrings.idleWarning), findsNothing);
    await tester.pump(ms(200));
    await tester.pump();
    expect(find.text(AuthStrings.idleWarning), findsOneWidget);
    await tester.pump(ms(1000));
    await tester.pumpAndSettle();
  });

  testWidgets('"Stay signed in" sends no request and restarts the client '
      'timers', (tester) async {
    final (:session, :adapter) = await pump(tester);
    await tester.pump(ms(550));
    await tester.pump();
    expect(find.text(AuthStrings.idleWarning), findsOneWidget);

    await tester.tap(find.text('Stay signed in'));
    await tester.pump();
    await tester.pump(ms(400));
    expect(find.text(AuthStrings.idleWarning), findsNothing);
    expect(adapter.requests, isEmpty);
    expect(session.logouts, isEmpty);
    expect(session.refreshes, 0);

    // The old deadline (1000 ms after the start) passes: still signed in.
    await tester.pump(ms(300));
    expect(session.logouts, isEmpty);
    // A new idle period gives the warning again, then the sign-out.
    await tester.pump(ms(200));
    await tester.pump();
    expect(find.text(AuthStrings.idleWarning), findsOneWidget);
    await tester.pump(ms(1000));
    await tester.pumpAndSettle();
    expect(session.logouts, [AuthStrings.idleNotice]);
    expect(adapter.requests, isEmpty);
  });

  testWidgets('"Sign out" in the dialog signs out without a notice', (
    tester,
  ) async {
    final (:session, :adapter) = await pump(tester);
    await tester.pump(ms(550));
    await tester.pump();
    await tester.tap(find.text('Sign out'));
    await tester.pump();
    await tester.pump(ms(400));
    expect(session.logouts, [null]);
    await tester.pump(ms(1500));
    expect(session.logouts, hasLength(1));
  });

  testWidgets('input while the warning is open does not reset it', (
    tester,
  ) async {
    final (:session, :adapter) = await pump(tester);
    await tester.pump(ms(550));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pump(ms(500));
    await tester.pumpAndSettle();
    expect(session.logouts, [AuthStrings.idleNotice]);
  });

  testWidgets('does nothing while signed out', (tester) async {
    final (:session, :adapter) = await pump(
      tester,
      state: const SessionSignedOut(),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(find.text(AuthStrings.idleWarning), findsNothing);
    expect(session.logouts, isEmpty);
  });
}

Duration _ms(int n) => Duration(milliseconds: n);
