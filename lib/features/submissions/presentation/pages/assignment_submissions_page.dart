import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/utils/date_format.dart';
import '../../../assignments/assignments_strings.dart';
import '../../../assignments/presentation/viewmodels/assignment_detail_view_model.dart';
import '../../../courses/courses_strings.dart';
import '../../../courses/presentation/widgets/offering_not_found_view.dart';
import '../../../courses/presentation/viewmodels/offering_summary_provider.dart';
import '../../../courses/presentation/widgets/offering_shell.dart';
import '../../../director/presentation/viewmodels/director_assignment_detail_view_model.dart';
import '../../submissions_strings.dart';
import '../widgets/staff_submissions_table.dart';

/// `/offerings/:offeringId/assignments/:assignmentId/submissions`: the
/// submissions of one assignment with their grades, inside the offering shell
/// (Assignments tab). The assignment (title, due date, maximum mark) is found
/// in the offering's assignment list (a bounded search): the staff list for TA
/// and Lecturer, the D98 list for the Course Director (who gets `403` on the
/// staff list).
class AssignmentSubmissionsPage extends ConsumerWidget {
  const AssignmentSubmissionsPage({
    super.key,
    required this.offeringId,
    required this.assignmentId,
  });

  final String offeringId;
  final String assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final director = ref.watch(offeringDirectorProvider(offeringId));
    return OfferingShell(
      offeringId: offeringId,
      tab: director ? OfferingTab.directorAssignments : OfferingTab.assignments,
      builder: (context, offering) =>
          _Submissions(offering: offering, assignmentId: assignmentId),
    );
  }
}

/// The part of an assignment this page shows. It comes from the staff list or
/// from the D98 list, so it has no instructions.
class _AssignmentHeader {
  const _AssignmentHeader({
    required this.id,
    required this.title,
    required this.dueAt,
    required this.maxMark,
  });

  final String id;
  final String title;
  final DateTime dueAt;
  final double maxMark;
}

class _Submissions extends ConsumerWidget {
  const _Submissions({required this.offering, required this.assignmentId});

  final OfferingContext offering;
  final String assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final director = offering.isDirector;
    // Only the list the role may read is watched: the other one is `403`.
    final AsyncValue<_AssignmentHeader> assignment;
    final VoidCallback retry;
    if (director) {
      final provider = directorAssignmentDetailViewModelProvider(
        offering.offeringId,
        assignmentId,
      );
      assignment = ref
          .watch(provider)
          .whenData(
            (a) => _AssignmentHeader(
              id: a.id,
              title: a.title,
              dueAt: a.dueAt,
              maxMark: a.maxMark,
            ),
          );
      retry = () => ref.invalidate(provider);
    } else {
      final provider = assignmentDetailViewModelProvider(
        offering.offeringId,
        assignmentId,
      );
      assignment = ref
          .watch(provider)
          .whenData(
            (a) => _AssignmentHeader(
              id: a.id,
              title: a.title,
              dueAt: a.dueAt,
              maxMark: a.maxMark,
            ),
          );
      retry = () => ref.invalidate(provider);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.go(
              director
                  ? Routes.directorAssignments(offering.offeringId)
                  : Routes.assignment(offering.offeringId, assignmentId),
            ),
            icon: const Icon(Icons.arrow_back),
            label: Text(
              director
                  ? SubmissionsStrings.backToAssignments
                  : SubmissionsStrings.backToAssignment,
            ),
          ),
        ),
        if (assignment.hasError && assignment.error is NotFoundFailure)
          const OfferingNotFoundView()
        else
          AsyncValueView<_AssignmentHeader>(
            value: assignment,
            onRetry: retry,
            data: (a) => _Loaded(offering: offering, assignment: a),
          ),
      ],
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.offering, required this.assignment});

  final OfferingContext offering;
  final _AssignmentHeader assignment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            '${SubmissionsStrings.submissionsTitle}: ${assignment.title}',
            style: theme.textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            Text(
              '${AssignmentsStrings.due}: ${formatDateTime(assignment.dueAt)}',
            ),
            Text(
              '${AssignmentsStrings.maxMark}: '
              '${formatMark(assignment.maxMark)}',
            ),
          ],
        ),
        // Only a Lecturer of this offering: the control is not in the tree for
        // a TA, a Course Director or a student.
        if (offering.isLecturer) ...[
          const SizedBox(height: 16),
          LecturerPublishBar(
            offeringId: offering.offeringId,
            assignmentId: assignment.id,
          ),
        ],
        const SizedBox(height: 16),
        StaffSubmissionsTable(
          offering: offering,
          assignmentId: assignment.id,
          maxMark: assignment.maxMark,
        ),
        const SizedBox(height: 8),
        Text(CoursesStrings.downloadHint, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
