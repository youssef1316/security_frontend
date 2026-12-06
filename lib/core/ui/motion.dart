import 'package:flutter/material.dart';

/// The motion tokens (FD15). Motion only shows a change of state, and it is
/// finite: nothing here loops, so `pumpAndSettle` still settles.
///
/// Read them with [AppMotion.of]: every duration is [Duration.zero] when the
/// platform asks for reduced motion (`MediaQuery.disableAnimations`).
@immutable
class AppMotion {
  const AppMotion._({
    required this.quick,
    required this.standard,
    required this.entrance,
  });

  /// Button state changes and the focus ring appearing: 120 ms, ease out.
  final Duration quick;
  static const Curve quickCurve = Curves.easeOut;

  /// Content fading in when data arrives, and error text appearing: 180 ms,
  /// Material emphasised decelerate.
  final Duration standard;
  static const Curve standardCurve = Cubic(0.2, 0, 0, 1);

  /// The one authored moment, the sign-in panel: 240 ms.
  final Duration entrance;
  static const Curve entranceCurve = Cubic(0.05, 0.7, 0.1, 1);

  static const AppMotion normal = AppMotion._(
    quick: Duration(milliseconds: 120),
    standard: Duration(milliseconds: 180),
    entrance: Duration(milliseconds: 240),
  );

  static const AppMotion none = AppMotion._(
    quick: Duration.zero,
    standard: Duration.zero,
    entrance: Duration.zero,
  );

  /// The tokens for [context]: all zero when animations are disabled.
  static AppMotion of(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? none : normal;
}

/// Fades its child in once, when it is first built (incoming only).
///
/// It is not an `AnimatedSwitcher`: the old child is never kept alive, so a
/// finder that expects the old child to be gone still passes. Hit testing and
/// semantics stay on at every opacity. With [reveal], the height also grows
/// from zero (for error text). Under reduced motion the first frame is
/// already the final state.
class FadeIn extends StatelessWidget {
  const FadeIn({super.key, required this.child, this.reveal = false});

  final Widget child;
  final bool reveal;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: motion.standard,
      curve: AppMotion.standardCurve,
      child: child,
      builder: (context, value, child) {
        final faded = Opacity(
          opacity: value,
          alwaysIncludeSemantics: true,
          child: child,
        );
        if (!reveal || value >= 1) return faded;
        return ClipRect(
          child: Align(
            alignment: AlignmentDirectional.topStart,
            heightFactor: value,
            child: faded,
          ),
        );
      },
    );
  }
}
