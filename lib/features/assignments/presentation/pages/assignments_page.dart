import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../../courses/presentation/widgets/offering_shell.dart';
import '../../assignments_providers.dart';
import '../../assignments_strings.dart';
import '../../domain/entities/assignment.dart';
import '../viewmodels/assignments_view_model.dart';
import '../widgets/assignment_form_dialog.dart';

/// `/offerings/:offeringId/assignments`: the assignments by due date. Staff
/// (TA, Lecturer) also get "New assignment"; Edit is on the detail page.
class AssignmentsPage extends StatelessWidget {
  const AssignmentsPage({super.key, required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context) {
    return OfferingShell(
      offeringId: offeringId,
      tab: OfferingTab.assignments,
      actionsBuilder: (offering) => [
        if (offering.isStaff)
          Builder(
            builder: (context) => FilledButton.icon(
              onPressed: () => unawaited(
                showAssignmentFormDialog(
                  context,
                  offeringId: offering.offeringId,
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text(AssignmentsStrings.newAssignment),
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
    final assignments = ref.watch(assignmentsViewModelProvider(offeringId));
    final now = ref.watch(clockProvider)();
    void open(Assignment a) => context.go(Routes.assignment(offeringId, a.id));
    return AsyncValueView<Paged<Assignment>>(
      value: assignments,
      onRetry: () => ref.invalidate(assignmentsViewModelProvider(offeringId)),
      data: (page) => PagedTable<Assignment>(
        emptyText: AssignmentsStrings.noAssignments,
        page: page,
        onPageChanged: (p) => ref
            .read(assignmentsViewModelProvider(offeringId).notifier)
            .goToPage(p),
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
          PagedColumn(
            'Deadline',
            (a) => a.isOverdueAt(now)
                ? const StatusChip(
                    AssignmentsStrings.overdue,
                    tone: StatusTone.warning,
                  )
                : const SizedBox.shrink(),
          ),
        ],
        rowActions: (a) => [
          TextButton(
            onPressed: () => open(a),
            child: const Text(AssignmentsStrings.open),
          ),
        ],
      ),
    );
  }
}
