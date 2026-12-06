import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/confirm_dialog.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../../courses/presentation/widgets/offering_shell.dart';
import '../../director_strings.dart';
import '../../domain/entities/staff.dart';
import '../viewmodels/end_staff_assignment_view_model.dart';
import '../viewmodels/offering_staff_view_model.dart';
import '../widgets/assign_staff_dialog.dart';
import '../widgets/passing_grade_dialog.dart';

/// `/director/offerings/:offeringId/staff`: the TA and Lecturer rows of a
/// directed offering (no email), "Assign staff" and "End assignment".
class OfferingStaffPage extends StatelessWidget {
  const OfferingStaffPage({super.key, required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context) {
    return OfferingShell(
      offeringId: offeringId,
      tab: OfferingTab.directorStaff,
      actionsBuilder: (offering) => [
        Builder(
          builder: (context) => FilledButton.icon(
            onPressed: () => unawaited(
              showAssignStaffDialog(context, offeringId: offering.offeringId),
            ),
            icon: const Icon(Icons.person_add_alt),
            label: const Text(DirectorStrings.assignStaff),
          ),
        ),
        _PassingGradeButton(offering: offering),
      ],
      builder: (context, offering) =>
          _StaffList(offeringId: offering.offeringId),
    );
  }
}

/// "Passing grade": opens the dialog that changes the passing grade of the
/// offering. The current value is shown in the offering header.
class _PassingGradeButton extends StatelessWidget {
  const _PassingGradeButton({required this.offering});

  final OfferingContext offering;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => unawaited(
      showPassingGradeDialog(
        context,
        offeringId: offering.offeringId,
        current: offering.summary.passingGrade,
      ),
    ),
    icon: const Icon(Icons.rule),
    label: const Text(DirectorStrings.editPassingGrade),
  );
}

class _StaffList extends ConsumerWidget {
  const _StaffList({required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = offeringStaffViewModelProvider(offeringId);
    final staff = ref.watch(provider);
    final ending = endStaffAssignmentViewModelProvider(offeringId);
    final busy = ref.watch(ending.select((s) => s.busy));
    ref.listen(ending, (previous, next) {
      final message = next.errorMessage;
      if (message == null || message == previous?.errorMessage) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
    });
    return AsyncValueView<List<StaffMember>>(
      value: staff,
      onRetry: () => ref.invalidate(provider),
      data: (members) => PagedTable<StaffMember>(
        emptyText: DirectorStrings.noStaff,
        // The list is not paged: one page with every row.
        page: Paged<StaffMember>(
          items: members,
          page: 1,
          pageSize: members.isEmpty ? 1 : members.length,
          totalCount: members.length,
          totalPages: members.isEmpty ? 0 : 1,
        ),
        onPageChanged: (_) {},
        columns: [
          PagedColumn(
            'Name',
            (m) => ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Text(m.fullName),
            ),
          ),
          PagedColumn('University ID', (m) => Text(m.universityId ?? '–')),
          PagedColumn(
            'Role',
            (m) => StatusChip(m.role.apiName, tone: StatusTone.info),
          ),
          PagedColumn('Valid from', (m) => Text(formatDateTime(m.validFrom))),
          PagedColumn(
            'Valid until',
            (m) => Text(
              m.validUntil == null
                  ? DirectorStrings.noEndDate
                  : formatDateTime(m.validUntil!),
            ),
          ),
        ],
        rowActions: (m) => [
          TextButton.icon(
            onPressed: busy ? null : () => _confirmEnd(context, ref, m),
            icon: const Icon(Icons.person_remove_outlined),
            label: const Text(DirectorStrings.endAssignment),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmEnd(
    BuildContext context,
    WidgetRef ref,
    StaffMember member,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: DirectorStrings.endAssignmentTitle,
      message: DirectorStrings.endAssignmentMessage(
        member.fullName,
        member.role.label,
      ),
      confirmLabel: DirectorStrings.endAssignment,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final view = View.of(context);
    final direction = Directionality.of(context);
    final provider = endStaffAssignmentViewModelProvider(offeringId);
    await ref.read(provider.notifier).end(member.userId, member.role);
    if (!context.mounted) return;
    if (ref.read(provider).errorMessage != null) return;
    messenger?.showSnackBar(
      const SnackBar(content: Text(DirectorStrings.assignmentEnded)),
    );
    unawaited(
      SemanticsService.sendAnnouncement(
        view,
        DirectorStrings.assignmentEnded,
        direction,
      ),
    );
  }
}
