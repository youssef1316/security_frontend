import 'package:flutter/widgets.dart';

import 'reduced_motion.dart';

/// Sets `MediaQuery.disableAnimations` when the browser asks for reduced
/// motion, so every widget that respects the flag complies, and so does
/// `AppMotion`. Used once, in `MaterialApp.router(builder:)`.
class ReducedMotionScope extends StatefulWidget {
  const ReducedMotionScope({
    super.key,
    required this.child,
    this.read = prefersReducedMotion,
    this.listen = listenForReducedMotion,
  });

  final Widget child;

  /// Reads the setting. Replaced in tests.
  final bool Function() read;

  /// Listens for changes. Replaced in tests.
  final void Function() Function(void Function(bool reduced) onChange) listen;

  @override
  State<ReducedMotionScope> createState() => _ReducedMotionScopeState();
}

class _ReducedMotionScopeState extends State<ReducedMotionScope> {
  late bool _reduced = widget.read();
  void Function()? _cancel;

  @override
  void initState() {
    super.initState();
    _cancel = widget.listen((reduced) {
      if (mounted && reduced != _reduced) setState(() => _reduced = reduced);
    });
  }

  @override
  void dispose() {
    _cancel?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (!_reduced || media.disableAnimations) return widget.child;
    return MediaQuery(
      data: media.copyWith(disableAnimations: true),
      child: widget.child,
    );
  }
}
