import 'package:flutter/material.dart';

import '../breakpoints.dart';

/// Centres a form at most [formMaxWidth] wide, with its own focus order.
class ResponsiveForm extends StatelessWidget {
  const ResponsiveForm({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: formMaxWidth),
        child: SizedBox(
          width: double.infinity,
          child: FocusTraversalGroup(child: child),
        ),
      ),
    );
  }
}
