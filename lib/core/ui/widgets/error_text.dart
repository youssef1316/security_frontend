import 'package:flutter/material.dart';

import '../motion.dart';

/// An error as an icon plus text, in the scheme's error colour. The words
/// carry the meaning, never the colour alone, and screen readers announce
/// the text when it appears (live region). It fades in and grows into place
/// over 180 ms (nothing under reduced motion).
class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: FadeIn(
        reveal: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(Icons.error_outline, color: scheme.error, size: 20),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(message, style: TextStyle(color: scheme.error)),
            ),
          ],
        ),
      ),
    );
  }
}
