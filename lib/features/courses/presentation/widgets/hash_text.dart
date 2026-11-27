import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../courses_strings.dart';

/// The first 12 characters of a SHA-256 value.
String shortHash(String sha256) =>
    sha256.length <= 12 ? sha256 : sha256.substring(0, 12);

/// A SHA-256 shortened to 12 characters, selectable, with the full value in a
/// tooltip. With [copyButton] a button copies the full value. The value is
/// server text: it is shown with `SelectableText` only.
class HashText extends StatelessWidget {
  const HashText(this.sha256, {super.key, this.copyButton = false});

  final String sha256;
  final bool copyButton;

  @override
  Widget build(BuildContext context) {
    final text = Tooltip(
      message: sha256,
      child: SelectableText(shortHash(sha256)),
    );
    if (!copyButton) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: text),
        IconButton(
          tooltip: CoursesStrings.copyHash,
          icon: const Icon(Icons.copy, size: 18),
          onPressed: () async {
            final messenger = ScaffoldMessenger.maybeOf(context);
            await Clipboard.setData(ClipboardData(text: sha256));
            messenger?.showSnackBar(
              const SnackBar(content: Text(CoursesStrings.hashCopied)),
            );
          },
        ),
      ],
    );
  }
}
