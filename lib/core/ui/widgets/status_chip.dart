import 'package:flutter/material.dart';

import '../app_theme.dart';

enum StatusTone { neutral, info, success, warning, error }

/// A short status such as "Published" or "Late", drawn as a stamp: a
/// rectangle with a wash fill, a 1 px border in the tone's colour and text in
/// the tone's "on wash" colour. The text is always visible, so the colour is
/// never the only signal. Colours come from the Registry palette.
class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key, this.tone = StatusTone.neutral});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final registry = theme.registry;
    final (background, border, foreground) = switch (tone) {
      StatusTone.neutral => (
        scheme.secondaryContainer,
        scheme.secondary,
        scheme.onSecondaryContainer,
      ),
      StatusTone.info => (
        scheme.primaryContainer,
        scheme.primary,
        scheme.onPrimaryContainer,
      ),
      StatusTone.success => (
        registry.successContainer,
        registry.success,
        registry.onSuccessContainer,
      ),
      StatusTone.warning => (
        registry.warningContainer,
        registry.warning,
        registry.onWarningContainer,
      ),
      StatusTone.error => (
        scheme.errorContainer,
        scheme.error,
        scheme.onErrorContainer,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(badgeRadius),
        border: Border.all(color: border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
