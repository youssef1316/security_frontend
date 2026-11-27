import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/widgets/widgets.dart';

import 'support.dart';

void main() {
  testWidgets('ErrorText shows an icon and the text in the error colour', (
    tester,
  ) async {
    await tester.pumpWidget(testApp(const Scaffold(body: ErrorText('Bad'))));
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    final text = tester.widget<Text>(find.text('Bad'));
    final scheme = Theme.of(tester.element(find.text('Bad'))).colorScheme;
    expect(text.style?.color, scheme.error);
    expect(find.bySemanticsLabel('Bad'), findsWidgets);
  });

  testWidgets('StatusChip always shows its label', (tester) async {
    for (final tone in StatusTone.values) {
      await tester.pumpWidget(
        testApp(Scaffold(body: StatusChip('Published', tone: tone))),
      );
      expect(find.text('Published'), findsOneWidget);
    }
  });

  testWidgets('ResponsiveForm centres at 560', (tester) async {
    setWindow(tester, 1200, 800);
    await tester.pumpWidget(
      testApp(
        const Scaffold(
          body: ResponsiveForm(child: SizedBox(key: Key('f'), height: 10)),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const Key('f'))).width, 560);
    expect(tester.getCenter(find.byKey(const Key('f'))).dx, 600);
  });
}
