import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/week_groups.dart';
import '../../../courses/presentation/widgets/offering_not_found_view.dart';
import '../../../courses/presentation/widgets/offering_shell.dart';
import '../../../submissions/presentation/widgets/attempts_section.dart';
import '../../../submissions/presentation/widgets/submit_form.dart';
import '../../../submissions/submissions_strings.dart';
import '../../assignments_providers.dart';
import '../../assignments_strings.dart';
import '../../domain/entities/assignment.dart';
import '../viewmodels/assignment_detail_view_model.dart';
import '../widgets/assignment_form_dialog.dart';

/// `/offerings/:offeringId/assignments/:assignmentId`. The assignment is found
/// again in the offering's list. A student sees the submit form (hidden for a
/// completed enrolment) and their attempts. Staff (TA, Lecturer) get "Edit"
/// and "View submissions".
class AssignmentDetailPage extends StatelessWidget {
  const AssignmentDetailPage({
    super.key,
    required this.offeringId,
    required this.assignmentId,
  });

  final String offeringId;
  final String assignmentId;

  @override
  Widget build(BuildContext context) {
    return OfferingShell(
      offeringId: offeringId,
      tab: OfferingTab.weeks,
      builder: (context, offering) =>
          _AssignmentDetail(offering: offering, assignmentId: assignmentId),
    );
  }
}

class _AssignmentDetail extends ConsumerWidget {
  const _AssignmentDetail({required this.offering, required this.assignmentId});

  final OfferingContext offering;
  final String assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = assignmentDetailViewModelProvider(
      offering.offeringId,
      assignmentId,
    );
    final assignment = ref.watch(provider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            // Back to the week the assignment belongs to (all weeks while it loads).
            onPressed: () => context.go(
              assignment.value == null
                  ? Routes.offeringWeeks(offering.offeringId)
                  : Routes.offeringWeek(
                      offering.offeringId,
                      _weekOf(assignment.value!, offering.summary.weekCount),
                    ),
            ),
            icon: const Icon(Icons.arrow_back),
            label: const Text(AssignmentsStrings.backToAssignments),
          ),
        ),
        if (assignment.hasError && assignment.error is NotFoundFailure)
          const OfferingNotFoundView()
        else
          AsyncValueView<Assignment>(
            value: assignment,
            onRetry: () => ref.invalidate(provider),
            data: (a) => _Body(offering: offering, assignment: a),
          ),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.offering, required this.assignment});

  final OfferingContext offering;
  final Assignment assignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final overdue = assignment.isOverdueAt(ref.watch(clockProvider)());
    final instructions = assignment.instructions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(assignment.title, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${AssignmentsStrings.due}: ${formatDateTime(assignment.dueAt)}',
            ),
            Text(
              '${AssignmentsStrings.maxMark}: ${formatMark(assignment.maxMark)}',
            ),
            StatusChip(
              gradingLabel(assignment.isGraded, assignment.weightPercent),
              tone: assignment.isGraded ? StatusTone.info : StatusTone.neutral,
            ),
            Text(weekLabel(assignment.weekNumber)),
            if (overdue)
              const StatusChip(
                AssignmentsStrings.overdue,
                tone: StatusTone.warning,
              ),
          ],
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            AssignmentsStrings.instructions,
            style: theme.textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: 4),
        // Server text: plain `Text` only, never HTML and never auto-linked.
        Text(
          instructions == null || instructions.isEmpty
              ? AssignmentsStrings.noInstructions
              : instructions,
        ),
        if (offering.isStaff) ...[
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => unawaited(
                  showAssignmentFormDialog(
                    context,
                    offeringId: offering.offeringId,
                    existing: assignment,
                  ),
                ),
                icon: const Icon(Icons.edit),
                label: const Text(AssignmentsStrings.editAssignment),
              ),
              FilledButton.icon(
                onPressed: () => context.go(
                  Routes.assignmentSubmissions(
                    offering.offeringId,
                    assignment.id,
                  ),
                ),
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text(AssignmentsStrings.viewSubmissions),
              ),
            ],
          ),
        ],
        // Student actions.
        if (offering.isStudent) ...[
          const SizedBox(height: 24),
          if (offering.summary.readOnly)
            const Text(SubmissionsStrings.completed)
          else
            SubmitForm(
              key: ValueKey('submit-${offering.offeringId}-${assignment.id}'),
              offeringId: offering.offeringId,
              assignment: assignment,
              readOnly: offering.summary.readOnly,
            ),
          const SizedBox(height: 24),
          AttemptsSection(assignmentId: assignment.id),
        ],
      ],
    );
  }
}

/// The week section an assignment is shown in: its week, or null ("General")
/// when it has none or one outside the offering's weeks.
int? _weekOf(Assignment a, int weekCount) {
  final w = a.weekNumber;
  return w == null || w < 1 || w > weekCount ? null : w;
}
