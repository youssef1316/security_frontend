import 'package:flutter/material.dart';

/// The identity line at the foot of the extended navigation rail: who is
/// signed in and the active role. One text widget, so a test that looks for
/// the exact name or role text does not find it twice.
class RailIdentity extends StatelessWidget {
  const RailIdentity({super.key, required this.name, required this.role});

  /// The width of the extended rail (`minExtendedWidth`).
  static const double width = 220;

  final String name;
  final String role;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text.rich(
            TextSpan(
              style: style,
              children: [
                const TextSpan(text: 'Signed in as\n'),
                TextSpan(
                  text: '$name · $role',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
