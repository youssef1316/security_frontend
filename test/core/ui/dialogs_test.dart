import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/app_theme.dart';
import 'package:frontend/core/ui/widgets/widgets.dart';
import 'package:frontend/core/utils/date_format.dart';

import 'support.dart';

/// A page with one button that opens a dialog and stores its result.
Widget _opener(Future<Object?> Function(BuildContext) open, List<Object?> out) {
  return testApp(
    Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () async => out.add(await open(context)),
          child: const Text('open'),
        ),
      ),
    ),
  );
}

void main() {
  group('showConfirmDialog', () {
    Future<List<Object?>> show(WidgetTester tester) async {
      final out = <Object?>[];
      await tester.pumpWidget(
        _opener(
          (c) => showConfirmDialog(
            c,
            title: 'Delete?',
            message: 'This cannot be undone.',
            confirmLabel: 'Delete',
            destructive: true,
          ),
          out,
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return out;
    }

    testWidgets('Confirm returns true', (tester) async {
      final out = await show(tester);
      expect(find.text('Delete?'), findsOneWidget);
      expect(find.text('This cannot be undone.'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(out, [true]);
    });

    testWidgets('Cancel returns false', (tester) async {
      final out = await show(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(out, [false]);
    });

    testWidgets('Esc returns false', (tester) async {
      final out = await show(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(out, [false]);
    });

    testWidgets('Enter confirms (Confirm is focused)', (tester) async {
      final out = await show(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(out, [true]);
    });
  });

  group('showOneTimeSecretDialog', () {
    final clipboard = <String?>[];

    setUp(() {
      clipboard.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              final args = call.arguments as Map<Object?, Object?>;
              clipboard.add(args['text'] as String?);
            }
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    Future<List<Object?>> show(
      WidgetTester tester, {
      DateTime? expiresAt,
    }) async {
      final out = <Object?>[];
      await tester.pumpWidget(
        _opener(
          (c) => showOneTimeSecretDialog(
            c,
            title: 'Temporary password',
            secret: 'Tr0ub4dor&3-xyz',
            explanation: 'Give this to the user.',
            expiresAt: expiresAt,
          ),
          out,
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return out;
    }

    FilledButton closeButton(WidgetTester tester) =>
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Close'));

    testWidgets('shows the secret, the warning and the expiry', (tester) async {
      final expires = DateTime.utc(2026, 11, 21, 14, 5);
      await show(tester, expiresAt: expires);
      expect(find.text('Temporary password'), findsOneWidget);
      expect(find.text('Give this to the user.'), findsOneWidget);
      expect(find.byType(SelectableText), findsOneWidget);
      expect(find.text('Tr0ub4dor&3-xyz'), findsOneWidget);
      expect(
        find.text('This is shown only once. It cannot be shown again.'),
        findsOneWidget,
      );
      expect(find.text('Expires: ${formatDateTime(expires)}'), findsOneWidget);
    });

    testWidgets('the secret is set in the bundled monospace font', (
      tester,
    ) async {
      await show(tester);
      final secret = tester.widget<SelectableText>(find.byType(SelectableText));
      expect(secret.style?.fontFamily, monoFontFamily);
      expect(secret.style?.fontSize, 18);
      expect(secret.style?.fontFamilyFallback, isNull);
    });

    testWidgets('no expiry line without expiresAt', (tester) async {
      await show(tester);
      expect(find.textContaining('Expires'), findsNothing);
    });

    testWidgets('Close is disabled until the box is ticked', (tester) async {
      final out = await show(tester);
      expect(closeButton(tester).onPressed, isNull);
      await tester.tap(find.text('Close'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Temporary password'), findsOneWidget);

      await tester.tap(find.text('I have saved it'));
      await tester.pump();
      expect(closeButton(tester).onPressed, isNotNull);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Temporary password'), findsNothing);
      expect(out, [null]);
    });

    testWidgets('Esc does not close it before it is saved', (tester) async {
      await show(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Temporary password'), findsOneWidget);
    });

    testWidgets('a tap outside does not close it', (tester) async {
      await show(tester);
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.text('Temporary password'), findsOneWidget);
    });

    testWidgets('Copy puts the secret on the clipboard and enables Close', (
      tester,
    ) async {
      await show(tester);
      expect(find.text('Copied'), findsNothing);
      await tester.tap(find.text('Copy'));
      await tester.pump();
      expect(clipboard, ['Tr0ub4dor&3-xyz']);
      expect(find.text('Copied'), findsOneWidget);
      expect(closeButton(tester).onPressed, isNotNull);
    });
  });
}
