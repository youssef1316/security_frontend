import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../courses/courses_strings.dart';
import '../../domain/entities/submission.dart';
import '../../submissions_strings.dart';
import '../viewmodels/my_submissions_view_model.dart';
import '../widgets/submission_columns.dart';

/// `/student/submissions`: the student's own submissions with Download. It
/// has no grade, mark or status at all: grades are on `/student/grades`.
class MySubmissionsPage extends ConsumerWidget {
  const MySubmissionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissions = ref.watch(mySubmissionsViewModelProvider);
    return RoleScaffold(
      title: SubmissionsStrings.mySubmissionsTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AsyncValueView<Paged<Submission>>(
            value: submissions,
            onRetry: () => ref.invalidate(mySubmissionsViewModelProvider),
            data: (page) => PagedTable<Submission>(
              emptyText: SubmissionsStrings.noSubmissions,
              page: page,
              onPageChanged: (p) =>
                  ref.read(mySubmissionsViewModelProvider.notifier).goToPage(p),
              columns: submissionColumns(withAssignment: true),
              rowActions: submissionRowActions,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            CoursesStrings.downloadHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
