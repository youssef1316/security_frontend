import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/audit_entry.dart';
import '../../security_strings.dart';

const JsonEncoder _pretty = JsonEncoder.withIndent('  ');

/// The text of a recorded value: pretty-printed JSON, or null when there is
/// none. Plain text only: it is never parsed as HTML or turned into a link.
String? prettyValues(Object? values) {
  if (values == null) return null;
  try {
    return _pretty.convert(values);
  } on JsonUnsupportedObjectError {
    return null;
  }
}

/// Shows the old and new values of an audit row as selectable monospace text.
/// For a row with no values (always the case for `grade.*`) it says "No
/// values recorded."
Future<void> showAuditDetailsDialog(BuildContext context, AuditEntry entry) =>
    showDialog<void>(
      context: context,
      builder: (context) => AuditDetailsDialog(entry: entry),
    );

class AuditDetailsDialog extends StatelessWidget {
  const AuditDetailsDialog({super.key, required this.entry});

  final AuditEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final oldText = prettyValues(entry.oldValues);
    final newText = prettyValues(entry.newValues);
    return AlertDialog(
      title: const Text(SecurityStrings.detailsTitle),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SelectableText(entry.action, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                formatDateTime(entry.occurredAt),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              if (oldText == null && newText == null)
                const Text(SecurityStrings.noValues)
              else ...[
                _Values(title: SecurityStrings.oldValues, text: oldText),
                const SizedBox(height: 16),
                _Values(title: SecurityStrings.newValues, text: newText),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(SecurityStrings.close),
        ),
      ],
    );
  }
}

class _Values extends StatelessWidget {
  const _Values({required this.title, required this.text});

  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        if (value == null)
          const Text(SecurityStrings.noValues)
        else
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SelectableText(
                value,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
      ],
    );
  }
}
