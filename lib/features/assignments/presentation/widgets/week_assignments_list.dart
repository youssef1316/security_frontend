import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/list_table.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/week_groups.dart';
import '../../../courses/courses_strings.dart';
import '../../../courses/presentation/widgets/offering_shell.dart';
import '../../assignments_providers.dart';
import '../../assignments_strings.dart';
import '../../domain/entities/assignment.dart';
import '../viewmodels/assignments_view_model.dart';

/// The assignments (submission points) of one week ([week] 1 to 12, or null
/// for "General"), in due-date order, each with a Graded or Ungraded badge.
/// Opening a row goes to the assignment page (submit, attempts, grades).
class WeekAssignmentsList extends ConsumerWidget {
  const WeekAssignmentsList({
    super.key,
    required this.offering,
    required this.week,
  });

  final OfferingContext offering;
  final int? week;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offeringId = offering.offeringId;
    final assignments = ref.watch(assignmentsViewModelProvider(offeringId));
    final now = ref.watch(clockProvider)();
    void open(Assignment a) => context.go(Routes.assignment(offeringId, a.id));
    return AsyncValueView<List<Assignment>>(
      value: assignments,
      onRetry: () => ref.invalidate(assignmentsViewModelProvider(offeringId)),
      data: (all) => ListTable<Assignment>(
        emptyText: CoursesStrings.noWeekAssignments,
        items: itemsInWeek(
          all,
          (a) => a.weekNumber,
          week,
          weekCount: offering.summary.weekCount,
        ),
        onRowTap: open,
        columns: [
          PagedColumn(
            'Title',
            (a) => ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(a.title),
            ),
          ),
          PagedColumn(
            AssignmentsStrings.gradingColumn,
            (a) => StatusChip(
              gradingLabel(a.isGraded, a.weightPercent),
              tone: a.isGraded ? StatusTone.info : StatusTone.neutral,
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
