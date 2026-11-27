import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/date_format.dart';

/// Shows a secret (for example a temporary password) exactly once.
///
/// The secret is only a parameter of this call. It is never stored in a
/// provider or a static field and never logged. The dialog cannot be closed
/// (button, Esc or tap outside) until the user ticks "I have saved it" or
/// has copied the secret.
Future<void> showOneTimeSecretDialog(
  BuildContext context, {
  required String title,
  required String secret,
  required String explanation,
  DateTime? expiresAt,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _OneTimeSecretDialog(
      title: title,
      secret: secret,
      explanation: explanation,
      expiresAt: expiresAt,
    ),
  );
}

class _OneTimeSecretDialog extends StatefulWidget {
  const _OneTimeSecretDialog({
    required this.title,
    required this.secret,
    required this.explanation,
    required this.expiresAt,
  });

  final String title;
  final String secret;
  final String explanation;
  final DateTime? expiresAt;

  @override
  State<_OneTimeSecretDialog> createState() => _OneTimeSecretDialogState();
}

class _OneTimeSecretDialogState extends State<_OneTimeSecretDialog> {
  bool _saved = false;
  bool _copied = false;
  bool _copyFailed = false;

  bool get _canClose => _saved || _copied;

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.secret));
      if (!mounted) return;
      setState(() {
        _copied = true;
        _copyFailed = false;
      });
    } on Object {
      // The browser can refuse clipboard access. The message never includes
      // the error (it could carry the secret).
      if (!mounted) return;
      setState(() => _copyFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final expiresAt = widget.expiresAt;
    return PopScope(
      canPop: _canClose,
      child: AlertDialog(
        title: Text(widget.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.explanation),
              const SizedBox(height: 16),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(
                    widget.secret,
                    style: theme.textTheme.titleMedium?.copyWith(
                      // Only Roboto is bundled (FD9), so on CanvasKit this can
                      // fall back to it; the text is still selectable.
                      fontFamily: 'monospace',
                      fontFamilyFallback: const ['Courier New', 'Roboto'],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _copy,
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy'),
                ),
              ),
              Semantics(
                liveRegion: true,
                child: _copied
                    ? const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text('Copied'),
                      )
                    : _copyFailed
                    ? Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Could not copy. Select the text and copy it.',
                          style: TextStyle(color: scheme.error),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_outlined, color: scheme.error),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'This is shown only once. It cannot be shown again.',
                    ),
                  ),
                ],
              ),
              if (expiresAt != null) ...[
                const SizedBox(height: 8),
                Text('Expires: ${formatDateTime(expiresAt)}'),
              ],
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _saved,
                onChanged: (value) => setState(() => _saved = value ?? false),
                title: const Text('I have saved it'),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: _canClose ? () => Navigator.of(context).pop() : null,
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
