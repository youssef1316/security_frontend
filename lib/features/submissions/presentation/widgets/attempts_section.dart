import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../courses/courses_strings.dart';
import '../../domain/entities/submission.dart';
import '../../submissions_strings.dart';
import '../viewmodels/assignment_attempts_view_model.dart';
import 'submission_columns.dart';

/// "My attempts for this assignment", each with Download.
class AttemptsSection extends ConsumerWidget {
  const AttemptsSection({super.key, required this.assignmentId});

  final String assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attempts = ref.watch(
      assignmentAttemptsViewModelProvider(assignmentId),
    );
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            SubmissionsStrings.attempts,
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        AsyncValueView<List<Submission>>(
          value: attempts,
          onRetry: () =>
              ref.invalidate(assignmentAttemptsViewModelProvider(assignmentId)),
          data: (list) => PagedTable<Submission>(
            emptyText: SubmissionsStrings.noAttempts,
            page: Paged<Submission>(
              items: list,
              page: 1,
              pageSize: list.isEmpty ? 1 : list.length,
              totalCount: list.length,
              totalPages: 1,
            ),
            onPageChanged: (_) {},
            columns: submissionColumns(withAssignment: false),
            rowActions: submissionRowActions,
          ),
        ),
        const SizedBox(height: 8),
        Text(CoursesStrings.downloadHint, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
