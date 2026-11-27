import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/widgets/password_field.dart';

void main() {
  Future<TextEditingController> pump(WidgetTester tester) async {
    final controller = TextEditingController(text: 'S3cret!Passw0rd');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PasswordField(
            controller: controller,
            label: 'New password',
            autofillHint: AutofillHints.newPassword,
          ),
        ),
      ),
    );
    return controller;
  }

  TextField field(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField));

  testWidgets('starts hidden with the safe settings', (tester) async {
    await pump(tester);
    final f = field(tester);
    expect(f.obscureText, isTrue);
    expect(f.autocorrect, isFalse);
    expect(f.enableSuggestions, isFalse);
    expect(f.autofillHints, [AutofillHints.newPassword]);
    expect(find.byTooltip('Show password'), findsOneWidget);
  });

  testWidgets('the eye button toggles visibility, settings stay safe', (
    tester,
  ) async {
    final controller = await pump(tester);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(field(tester).obscureText, isFalse);
    expect(field(tester).autocorrect, isFalse);
    expect(field(tester).enableSuggestions, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
    // Toggling never changes the typed value.
    expect(controller.text, 'S3cret!Passw0rd');

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(field(tester).obscureText, isTrue);
  });

  testWidgets('a new field starts hidden again (the choice is not kept)', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(field(tester).obscureText, isFalse);

    await tester.pumpWidget(const SizedBox());
    await pump(tester);
    expect(field(tester).obscureText, isTrue);
  });
}
