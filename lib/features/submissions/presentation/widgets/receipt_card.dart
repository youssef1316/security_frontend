import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/file_pick_field.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../../courses/presentation/widgets/hash_text.dart';
import '../../domain/entities/submission.dart';
import '../../submissions_strings.dart';

/// The receipt of a new submission: attempt number, file name, size, SHA-256
/// (12 characters, with a copy button), time, and a Late chip when the server
/// says so. The file name is shown with `Text` only.
class ReceiptCard extends StatelessWidget {
  const ReceiptCard({super.key, required this.submission});

  final Submission submission;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.check_circle_outline,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    SubmissionsStrings.receiptTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _Line('Attempt', Text('${submission.attemptNo}')),
            _Line('File', Text(submission.originalFilename)),
            _Line('Size', Text(formatFileSize(submission.sizeBytes))),
            _Line('SHA-256', HashText(submission.sha256, copyButton: true)),
            _Line('Submitted', Text(formatDateTime(submission.submittedAt))),
            if (submission.isLate)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: StatusChip(
                  SubmissionsStrings.lateLabel,
                  tone: StatusTone.warning,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              '$label:',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            flex: 4,
            child: Align(alignment: Alignment.centerLeft, child: value),
          ),
        ],
      ),
    );
  }
}
