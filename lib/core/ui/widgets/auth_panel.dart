import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../breakpoints.dart';
import '../motion.dart';
import 'registry_rule.dart';

/// Widest sign-in panel.
const double authPanelMaxWidth = 440;

/// How far the panel rises while it fades in.
const double entranceRise = 8;

/// The sign-in frame: one white panel, at most 440 wide and centred, with the
/// registry rule at its head. Used by the sign-in page and available to
/// `/change-password`. It adds no fields or buttons of its own.
///
/// The panel makes the one authored entrance of the app: it fades in and
/// rises 8 px over 240 ms, once, on first build (nothing under reduced
/// motion).
class AuthPanel extends StatelessWidget {
  const AuthPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final padding = WindowSize.of(context) == WindowSize.compact ? 20.0 : 32.0;
    final radius = BorderRadius.circular(dialogRadius);
    final motion = AppMotion.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: motion.entrance,
      curve: AppMotion.entranceCurve,
      builder: (context, value, child) => Opacity(
        opacity: value,
        alwaysIncludeSemantics: true,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * entranceRise),
          child: child,
        ),
      ),
      child: _panel(context, padding, radius),
    );
  }

  Widget _panel(BuildContext context, double padding, BorderRadius radius) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: authPanelMaxWidth),
        child: SizedBox(
          width: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: radius,
            ),
            position: DecorationPosition.background,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: scheme.outlineVariant),
              ),
              position: DecorationPosition.foreground,
              child: ClipRRect(
                borderRadius: radius,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: RegistryRule(),
                    ),
                    Padding(
                      padding: EdgeInsets.all(padding),
                      child: FocusTraversalGroup(child: child),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
