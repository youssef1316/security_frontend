import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/app_theme.dart';

import 'support.dart';

void main() {
  final theme = buildTheme(Brightness.light);

  group('button themes resolve the gap ring', () {
    final styles = {
      'filled': theme.filledButtonTheme.style!,
      'outlined': theme.outlinedButtonTheme.style!,
      'text': theme.textButtonTheme.style!,
      'icon': theme.iconButtonTheme.style!,
    };
    for (final entry in styles.entries) {
      test('${entry.key} button: focused shows the ring, idle does not', () {
        final focused = entry.value.shape!.resolve({WidgetState.focused});
        final idle = entry.value.shape!.resolve(<WidgetState>{});
        expect(focused, isA<GapRingBorder>());
        expect((focused as GapRingBorder).ring, 1);
        expect(focused.ringColor, theme.colorScheme.primary);
        expect((idle as GapRingBorder).ring, 0);
        expect(idle.radius, controlRadius);
      });
    }

    test('buttons animate in 120 ms and are at least 48 x 48', () {
      for (final style in styles.values) {
        expect(style.animationDuration, buttonAnimationDuration);
        expect(style.minimumSize!.resolve({}), minTapTarget);
      }
    });
  });

  testWidgets('a keyboard-focused FilledButton draws the ring', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      testApp(
        Center(
          child: FilledButton(
            focusNode: node,
            onPressed: () {},
            child: const Text('Save'),
          ),
        ),
      ),
    );
    ShapeBorder? shapeOf() => tester
        .widget<Material>(
          find.descendant(
            of: find.byType(FilledButton),
            matching: find.byType(Material),
          ),
        )
        .shape;

    expect((shapeOf()! as GapRingBorder).ring, 0);
    // A key press switches Flutter to keyboard focus highlighting.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(node.hasFocus, isTrue);
    expect((shapeOf()! as GapRingBorder).ring, 1);
  });

  test('GapRingBorder lerps the ring and keeps its type', () {
    const off = GapRingBorder();
    const on = GapRingBorder(ring: 1);
    final half = ShapeBorder.lerp(off, on, 0.5);
    expect(half, isA<GapRingBorder>());
    expect((half! as GapRingBorder).ring, closeTo(0.5, 1e-9));
  });
}
