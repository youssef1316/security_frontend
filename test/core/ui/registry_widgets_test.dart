import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/app_theme.dart';
import 'package:frontend/core/ui/widgets/widgets.dart';

import 'support.dart';

void main() {
  testWidgets('RegistryRule is 4 px: two 1 px lines with a 2 px gap', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(const Align(alignment: Alignment.topLeft, child: RegistryRule())),
    );
    expect(tester.getSize(find.byType(RegistryRule)).height, 4);
    final lines = tester.widgetList<ColoredBox>(
      find.descendant(
        of: find.byType(RegistryRule),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(lines.length, 2);
    expect(lines.every((l) => l.color == RegistryPalette.rule), isTrue);
  });

  testWidgets('AppScaffold ends its app bar in the registry rule', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(const AppScaffold(title: 'Home', body: Text('Body'))),
    );
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(RegistryRule),
      ),
      findsOneWidget,
    );
  });

  testWidgets('StatusChip is a 4 px stamp: word, wash fill, tone border', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const Column(
          children: [
            StatusChip('Late', tone: StatusTone.warning),
            StatusChip('Done', tone: StatusTone.success),
          ],
        ),
      ),
    );
    expect(find.text('Late'), findsOneWidget);
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.widgetWithText(StatusChip, 'Late'),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, RegistryPalette.warningWash);
    expect(decoration.borderRadius, BorderRadius.circular(badgeRadius));
    expect((decoration.border! as Border).top.color, RegistryPalette.warning);
  });

  testWidgets('InlineNotice keeps a live region and its text', (tester) async {
    await tester.pumpWidget(
      testApp(const InlineNotice('You were signed out.')),
    );
    expect(find.text('You were signed out.'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(InlineNotice)),
      matchesSemantics(label: 'You were signed out.', isLiveRegion: true),
    );
  });

  testWidgets('AuthPanel is at most 440 wide, centred, with the rule', (
    tester,
  ) async {
    setWindow(tester, 1280, 900);
    await tester.pumpWidget(testApp(const AuthPanel(child: Text('Inside'))));
    final panel = tester.getRect(find.byType(AuthPanel));
    expect(panel.width, 1280);
    final box = tester.getSize(
      find
          .descendant(
            of: find.byType(AuthPanel),
            matching: find.byType(ConstrainedBox),
          )
          .first,
    );
    expect(box.width, authPanelMaxWidth);
    expect(
      find.descendant(
        of: find.byType(AuthPanel),
        matching: find.byType(RegistryRule),
      ),
      findsOneWidget,
    );
    expect(find.text('Inside'), findsOneWidget);
  });
}
