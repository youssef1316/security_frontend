import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/app_theme.dart';

/// WCAG 2.x contrast ratio of two opaque colours.
double contrast(Color a, Color b) {
  double luminance(Color c) {
    double channel(double v) => v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * channel(c.r) +
        0.7152 * channel(c.g) +
        0.0722 * channel(c.b);
  }

  final l1 = luminance(a);
  final l2 = luminance(b);
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

/// Recomputes every non-exempt row of the contrast table in
/// `docs/redesign/proposal-A.md` (section 2.2) from the built theme, so the
/// claim in FD15 stays true if a colour changes.
void main() {
  final theme = buildTheme(Brightness.light);
  final s = theme.colorScheme;
  final r = theme.registry;

  final ink = s.onSurface;
  final muted = s.onSurfaceVariant;
  final sheet = s.surfaceContainerLowest;
  final ground = s.surface;
  final board = s.surfaceContainer;
  final groundLow = s.surfaceContainerLow;
  final boardHighest = s.surfaceContainerHighest;

  // (name, foreground, background, needed)
  final rows = <(String, Color, Color, double)>[
    ('ink on sheet', ink, sheet, 4.5),
    ('ink on ground', ink, ground, 4.5),
    ('ink on board', ink, board, 4.5),
    ('ink on ground low', ink, groundLow, 4.5),
    ('ink on board highest', ink, boardHighest, 4.5),
    ('ink on selection', ink, r.selection, 4.5),
    ('ink on hover tint', ink, r.hoverTint, 4.5),
    ('petrol on hover tint', s.primary, r.hoverTint, 4.5),
    ('ink muted on hover tint', muted, r.hoverTint, 4.5),
    ('ink muted on sheet', muted, sheet, 4.5),
    ('ink muted on ground', muted, ground, 4.5),
    ('ink muted on ground low', muted, groundLow, 4.5),
    ('ink muted on board', muted, board, 4.5),
    ('ink muted on petrol wash', muted, s.primaryContainer, 4.5),
    ('on petrol on petrol', s.onPrimary, s.primary, 4.5),
    ('on petrol on petrol deep', s.onPrimary, r.primaryHover, 4.5),
    ('on petrol on petrol pressed', s.onPrimary, r.primaryPressed, 4.5),
    ('petrol on sheet', s.primary, sheet, 4.5),
    ('petrol on ground', s.primary, ground, 4.5),
    ('petrol on board', s.primary, board, 4.5),
    (
      'on petrol wash on petrol wash',
      s.onPrimaryContainer,
      s.primaryContainer,
      4.5,
    ),
    (
      'on graphite wash on graphite wash',
      s.onSecondaryContainer,
      s.secondaryContainer,
      4.5,
    ),
    ('error on sheet', s.error, sheet, 4.5),
    ('error on ground', s.error, ground, 4.5),
    ('on error on error', s.onError, s.error, 4.5),
    ('on error wash on error wash', s.onErrorContainer, s.errorContainer, 4.5),
    ('success on sheet', r.success, sheet, 4.5),
    (
      'on success wash on success wash',
      r.onSuccessContainer,
      r.successContainer,
      4.5,
    ),
    ('warning on sheet', r.warning, sheet, 4.5),
    (
      'on warning wash on warning wash',
      r.onWarningContainer,
      r.warningContainer,
      4.5,
    ),
    (
      'sheet text on ink (snackbar, tooltip)',
      s.onInverseSurface,
      s.inverseSurface,
      4.5,
    ),
    (
      'petrol light on ink (snackbar action)',
      s.inversePrimary,
      s.inverseSurface,
      4.5,
    ),
    // Non-text (WCAG 1.4.11).
    ('outline on sheet', s.outline, sheet, 3),
    ('outline on ground', s.outline, ground, 3),
    ('outline on board', s.outline, board, 3),
    ('focus ring (petrol) on ground', s.primary, ground, 3),
    ('focus ring (petrol) on board', s.primary, board, 3),
    ('selected rail indicator (petrol) on board', s.primary, board, 3),
  ];

  group('contrast table (proposal A, section 2.2)', () {
    for (final (name, fg, bg, needed) in rows) {
      test('$name is at least $needed', () {
        expect(contrast(fg, bg), greaterThanOrEqualTo(needed));
      });
    }
  });

  test('computed ratios match the published table', () {
    // Spot checks of the figures printed in the proposal.
    expect(contrast(ink, sheet), closeTo(16.46, 0.01));
    expect(contrast(muted, sheet), closeTo(7.64, 0.01));
    expect(contrast(s.onPrimary, s.primary), closeTo(8.18, 0.01));
    expect(contrast(s.outline, sheet), closeTo(4.39, 0.01));
  });

  test('exempt rows stay exempt (decorative or disabled only)', () {
    // Ink disabled on sheet is below 4.5 on purpose (disabled controls are
    // exempt) and the rule line is decorative.
    expect(contrast(r.inkDisabled, sheet), lessThan(4.5));
    expect(contrast(r.ruleColor, board), lessThan(3));
  });
}
