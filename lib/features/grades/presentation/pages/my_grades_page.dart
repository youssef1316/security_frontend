import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/utils/date_format.dart';
import '../../../assignments/assignments_strings.dart';
import '../../domain/entities/student_grade.dart';
import '../../grades_strings.dart';
import '../viewmodels/my_grades_view_model.dart';

/// `/student/grades`: the published grades. Marks as "mark / maxMark",
/// feedback as plain wrapped text.
class MyGradesPage extends ConsumerWidget {
  const MyGradesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final grades = ref.watch(myGradesViewModelProvider);
    return RoleScaffold(
      title: GradesStrings.myGradesTitle,
      body: AsyncValueView<Paged<StudentGrade>>(
        value: grades,
        onRetry: () => ref.invalidate(myGradesViewModelProvider),
        data: (page) => PagedTable<StudentGrade>(
          emptyText: GradesStrings.noGrades,
          page: page,
          onPageChanged: (p) =>
              ref.read(myGradesViewModelProvider.notifier).goToPage(p),
          columns: [
            PagedColumn(
              'Assignment',
              (g) => ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: Text(g.assignmentTitle),
              ),
            ),
            PagedColumn(
              'Attempt',
              (g) => Text('${g.attemptNo}'),
              numeric: true,
            ),
            PagedColumn(
              'Mark',
              (g) => Text('${formatMark(g.mark)} / ${formatMark(g.maxMark)}'),
              numeric: true,
            ),
            PagedColumn(
              'Feedback',
              (g) => ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                // Server text: plain `Text` only, wrapped when long.
                child: Text(
                  (g.feedback == null || g.feedback!.isEmpty)
                      ? GradesStrings.noFeedback
                      : g.feedback!,
                ),
              ),
            ),
            PagedColumn('Released', (g) => Text(formatDateTime(g.releasedAt))),
          ],
        ),
      ),
    );
  }
}
