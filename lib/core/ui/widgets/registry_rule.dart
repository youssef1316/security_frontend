import 'package:flutter/material.dart';

import '../app_theme.dart';

/// The registry rule (FD15): the double hairline a bookkeeper draws under a
/// total. Two 1 px lines with a 2 px gap, 4 px in all. It is the signature of
/// the app and is used in exactly two places: under the app bar and at the
/// head of the sign-in panel. It is decoration only.
class RegistryRule extends StatelessWidget implements PreferredSizeWidget {
  const RegistryRule({super.key});

  static const double height = 4;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).registry.ruleColor;
    final line = SizedBox(height: 1, child: ColoredBox(color: color));
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Column(children: [line, const SizedBox(height: 2), line]),
      ),
    );
  }
}
