import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/app_theme.dart';

void main() {
  for (final brightness in Brightness.values) {
    test('buildTheme(${brightness.name}) is Material 3 with the app font', () {
      final theme = buildTheme(brightness);
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, brightness);
      expect(theme.colorScheme.brightness, brightness);
      expect(theme.textTheme.bodyMedium?.fontFamily, appFontFamily);
      expect(theme.inputDecorationTheme.border, isA<OutlineInputBorder>());
      expect(theme.materialTapTargetSize, MaterialTapTargetSize.padded);
    });
  }

  test('light and dark use different colour schemes', () {
    expect(
      buildTheme(Brightness.light).colorScheme.surface,
      isNot(buildTheme(Brightness.dark).colorScheme.surface),
    );
  });

  test('the theme font is the bundled Atkinson family (FD9)', () {
    expect(appFontFamily, 'AtkinsonHyperlegibleNext');
    expect(monoFontFamily, 'AtkinsonHyperlegibleMono');
  });

  group('bundled fonts (FD9)', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final assets = RegExp(
      r'asset:\s*(assets/fonts/\S+)',
    ).allMatches(pubspec).map((m) => m.group(1)!).toList();

    test('pubspec declares the three families', () {
      for (final family in [
        'AtkinsonHyperlegibleNext',
        'AtkinsonHyperlegibleMono',
        'Roboto',
      ]) {
        expect(pubspec, contains('family: $family'));
      }
    });

    test('every declared font file exists and is a TrueType font', () {
      expect(assets.length, 8);
      for (final path in assets) {
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: path);
        expect(path, endsWith('.ttf'));
        final head = file.readAsBytesSync().sublist(0, 4);
        expect(head, [0, 1, 0, 0], reason: '$path is not a TrueType file');
      }
    });

    test('the licence files are present and name the OFL', () {
      for (final path in [
        'assets/fonts/AtkinsonHyperlegible_OFL.txt',
        'assets/fonts/AtkinsonHyperlegibleMono_OFL.txt',
      ]) {
        final text = File(path).readAsStringSync();
        expect(text, contains('SIL OPEN FONT LICENSE Version 1.1'));
      }
      expect(File('assets/fonts/Roboto_LICENSE.txt').existsSync(), isTrue);
    });

    test('unused Roboto weights are not bundled', () {
      for (final name in ['Italic', 'Medium', 'Bold']) {
        expect(File('assets/fonts/Roboto-$name.ttf').existsSync(), isFalse);
      }
    });
  });
}
