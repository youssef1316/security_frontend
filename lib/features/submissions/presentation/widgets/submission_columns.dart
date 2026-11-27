import 'package:flutter/material.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/ui/widgets/file_pick_field.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../../courses/presentation/widgets/file_download_button.dart';
import '../../../courses/presentation/widgets/hash_text.dart';
import '../../domain/entities/submission.dart';
import '../../submissions_strings.dart';

/// The columns of a list of the student's own submissions. There is no grade,
/// mark or status column on purpose.
List<PagedColumn<Submission>> submissionColumns({
  required bool withAssignment,
}) => [
  if (withAssignment)
    PagedColumn(
      'Assignment',
      (s) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260),
        child: Text(s.assignmentTitle),
      ),
    ),
  PagedColumn('Attempt', (s) => Text('${s.attemptNo}'), numeric: true),
  PagedColumn(
    'File',
    (s) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: Text(s.originalFilename),
    ),
  ),
  PagedColumn('Size', (s) => Text(formatFileSize(s.sizeBytes)), numeric: true),
  PagedColumn('Submitted', (s) => Text(formatDateTime(s.submittedAt))),
  PagedColumn('SHA-256', (s) => HashText(s.sha256)),
  PagedColumn(
    'Timing',
    (s) => s.isLate
        ? const StatusChip(
            SubmissionsStrings.lateLabel,
            tone: StatusTone.warning,
          )
        : const Text(SubmissionsStrings.onTime),
  ),
];

/// The Download button of a submission row.
List<Widget> submissionRowActions(Submission s) => [
  FileDownloadButton(
    fileLabel: s.originalFilename,
    pathBuilder: () => ApiPaths.studentSubmissionDownload(s.id),
  ),
];
