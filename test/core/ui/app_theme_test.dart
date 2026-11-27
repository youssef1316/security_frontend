import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/app_theme.dart';

void main() {
  for (final brightness in Brightness.values) {
    test('buildTheme(${brightness.name}) is Material 3 with Roboto', () {
      final theme = buildTheme(brightness);
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, brightness);
      expect(theme.colorScheme.brightness, brightness);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Roboto');
      expect(theme.inputDecorationTheme.border, isA<OutlineInputBorder>());
      expect(theme.materialTapTargetSize, MaterialTapTargetSize.padded);
    });
  }

  test('light and dark use different schemes from the same seed', () {
    expect(
      buildTheme(Brightness.light).colorScheme.surface,
      isNot(buildTheme(Brightness.dark).colorScheme.surface),
    );
  });

  test('the font family name is exactly Roboto (FD9)', () {
    expect(appFontFamily, 'Roboto');
  });
}
