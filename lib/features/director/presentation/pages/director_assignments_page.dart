import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/utils/date_format.dart';
import '../../../assignments/assignments_strings.dart';
import '../../../courses/presentation/widgets/offering_shell.dart';
import '../../director_strings.dart';
import '../../domain/entities/director_assignment.dart';
import '../viewmodels/director_assignments_view_model.dart';
import '../widgets/passing_grade_dialog.dart';

/// `/director/offerings/:offeringId/assignments`: the assignments of a
/// directed offering, for grading (D98). Title, due date and maximum mark
/// only (no instructions). A row opens its submissions.
class DirectorAssignmentsPage extends StatelessWidget {
  const DirectorAssignmentsPage({super.key, required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context) {
    return OfferingShell(
      offeringId: offeringId,
      tab: OfferingTab.directorAssignments,
      actionsBuilder: (offering) => [
        Builder(
          builder: (context) => OutlinedButton.icon(
            onPressed: () => unawaited(
              showPassingGradeDialog(
                context,
                offeringId: offering.offeringId,
                current: offering.summary.passingGrade,
              ),
            ),
            icon: const Icon(Icons.rule),
            label: const Text(DirectorStrings.editPassingGrade),
          ),
        ),
      ],
      builder: (context, offering) =>
          _AssignmentsList(offeringId: offering.offeringId),
    );
  }
}

class _AssignmentsList extends ConsumerWidget {
  const _AssignmentsList({required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = directorAssignmentsViewModelProvider(offeringId);
    final assignments = ref.watch(provider);
    void open(DirectorAssignment a) =>
        context.go(Routes.assignmentSubmissions(offeringId, a.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            DirectorStrings.assignmentsTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        AsyncValueView<Paged<DirectorAssignment>>(
          value: assignments,
          onRetry: () => ref.invalidate(provider),
          data: (page) => PagedTable<DirectorAssignment>(
            emptyText: DirectorStrings.noAssignments,
            page: page,
            onPageChanged: (p) => ref.read(provider.notifier).goToPage(p),
            onRowTap: open,
            columns: [
              PagedColumn(
                'Title',
                (a) => ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Text(a.title),
                ),
              ),
              PagedColumn('Due', (a) => Text(formatDateTime(a.dueAt))),
              PagedColumn(
                'Max mark',
                (a) => Text(formatMark(a.maxMark)),
                numeric: true,
              ),
            ],
            rowActions: (a) => [
              TextButton(
                onPressed: () => open(a),
                child: const Text(DirectorStrings.viewSubmissions),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
