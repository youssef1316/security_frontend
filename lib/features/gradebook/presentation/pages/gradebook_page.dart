import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/list_table.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../assignments/assignments_strings.dart';
import '../../../courses/presentation/widgets/offering_shell.dart';
import '../../domain/entities/gradebook.dart';
import '../../gradebook_strings.dart';
import '../viewmodels/gradebook_view_model.dart';
import '../widgets/gradebook_table.dart';

/// `/offerings/:offeringId/gradebook`: one row per student, one column per
/// assignment, the overall grade and Pass/Fail. Read-only, for staff and the
/// Course Director. A student gets the shell's fixed note and no request.
class GradebookPage extends StatelessWidget {
  const GradebookPage({super.key, required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context) {
    return OfferingShell(
      offeringId: offeringId,
      tab: OfferingTab.gradebook,
      builder: (context, offering) =>
          _GradebookBody(offeringId: offering.offeringId),
    );
  }
}

class _GradebookBody extends ConsumerWidget {
  const _GradebookBody({required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = gradebookViewModelProvider(offeringId);
    return AsyncValueView<Gradebook>(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      data: (gradebook) => _GradebookContent(
        gradebook: gradebook,
        onPageChanged: (p) => ref.read(provider.notifier).goToPage(p),
      ),
    );
  }
}

class _GradebookContent extends StatelessWidget {
  const _GradebookContent({
    required this.gradebook,
    required this.onPageChanged,
  });

  final Gradebook gradebook;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final students = gradebook.students;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          GradebookStrings.passingGradeValue(
            formatMark(gradebook.passingGrade),
          ),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        if (students.totalCount == 0)
          const ListTable<Object>(
            items: [],
            columns: [],
            emptyText: GradebookStrings.noStudents,
          )
        else if (gradebook.assignments.isEmpty)
          const ListTable<Object>(
            items: [],
            columns: [],
            emptyText: GradebookStrings.noAssignments,
          )
        else if (students.items.isEmpty)
          const ListTable<Object>(
            items: [],
            columns: [],
            emptyText: GradebookStrings.noStudents,
          )
        else
          GradebookTable(
            assignments: gradebook.assignments,
            students: students.items,
          ),
        if (students.totalCount > 0) ...[
          const SizedBox(height: 8),
          PagingControls(page: students, onPageChanged: onPageChanged),
        ],
      ],
    );
  }
}
