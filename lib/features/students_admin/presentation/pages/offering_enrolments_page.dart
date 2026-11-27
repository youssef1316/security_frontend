import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/confirm_dialog.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../domain/entities/admin_offering.dart';
import '../../domain/entities/enrolment.dart';
import '../../domain/entities/enrolment_status.dart';
import '../../students_admin_strings.dart';
import '../viewmodels/admin_offering_provider.dart';
import '../viewmodels/change_enrolment_status_view_model.dart';
import '../viewmodels/enrolment_filter_view_model.dart';
import '../viewmodels/offering_enrolments_view_model.dart';
import '../widgets/enrol_student_dialog.dart';
import '../widgets/enrolment_status_menu.dart';

/// `/students-admin/offerings/:offeringId/enrolments`: the header (course code,
/// title, year, term), a status filter, "Enrol a student" and the enrolments
/// (name, university ID, status, enrolled at; never email) with a "Change
/// status" menu per row. There is no link to course content, submissions or
/// grades.
class OfferingEnrolmentsPage extends ConsumerWidget {
  const OfferingEnrolmentsPage({super.key, required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offering = ref.watch(adminOfferingHeaderProvider(offeringId));
    return RoleScaffold(
      title: StudentsAdminStrings.enrolmentsTitle,
      body: offering.hasError && offering.error is NotFoundFailure
          ? const _OfferingNotFound()
          : AsyncValueView<AdminOffering>(
              value: offering,
              onRetry: () =>
                  ref.invalidate(adminOfferingHeaderProvider(offeringId)),
              data: (data) => _Content(offering: data),
            ),
    );
  }
}

class _OfferingNotFound extends StatelessWidget {
  const _OfferingNotFound();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ErrorText(notFoundMessage),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => context.go(Routes.enrolments),
              child: const Text(StudentsAdminStrings.backToOfferings),
            ),
          ],
        ),
      ),
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content({required this.offering});

  final AdminOffering offering;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final filter = ref.watch(enrolmentFilterProvider(offering.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.go(Routes.enrolments),
            icon: const Icon(Icons.arrow_back),
            label: const Text(StudentsAdminStrings.backToOfferings),
          ),
        ),
        Semantics(
          header: true,
          child: Text(
            '${offering.courseCode} · ${offering.courseTitle}',
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${offering.academicYear} · ${offering.term}',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: () => unawaited(
                showEnrolStudentDialog(context, offeringId: offering.id),
              ),
              icon: const Icon(Icons.person_add_alt),
              label: const Text(StudentsAdminStrings.enrolStudent),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Semantics(
          container: true,
          label: StudentsAdminStrings.filterLabel,
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                StudentsAdminStrings.filterLabel,
                style: theme.textTheme.labelLarge,
              ),
              ChoiceChip(
                label: const Text(StudentsAdminStrings.filterAll),
                selected: filter == null,
                onSelected: (_) => ref
                    .read(enrolmentFilterProvider(offering.id).notifier)
                    .select(null),
              ),
              for (final status in EnrolmentStatus.values)
                ChoiceChip(
                  label: Text(status.label),
                  selected: filter == status,
                  onSelected: (_) => ref
                      .read(enrolmentFilterProvider(offering.id).notifier)
                      .select(status),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _EnrolmentList(offeringId: offering.id),
      ],
    );
  }
}

class _EnrolmentList extends ConsumerWidget {
  const _EnrolmentList({required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = offeringEnrolmentsViewModelProvider(offeringId);
    final enrolments = ref.watch(provider);
    final changing = changeEnrolmentStatusViewModelProvider(offeringId);
    final busy = ref.watch(changing.select((s) => s.busy));
    ref.listen(changing, (previous, next) {
      final message = next.errorMessage;
      if (message == null || message == previous?.errorMessage) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
    });
    return AsyncValueView<Paged<Enrolment>>(
      value: enrolments,
      onRetry: () => ref.invalidate(provider),
      data: (page) => PagedTable<Enrolment>(
        emptyText: StudentsAdminStrings.noEnrolments,
        page: page,
        onPageChanged: (p) => ref.read(provider.notifier).goToPage(p),
        columns: [
          PagedColumn(
            'Student',
            // The name is server text: `Text` only.
            (e) => ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Text(e.fullName),
            ),
          ),
          PagedColumn('University ID', (e) => Text(e.universityId ?? '–')),
          PagedColumn(
            'Status',
            (e) => StatusChip(e.status.label, tone: _tone(e.status)),
          ),
          PagedColumn('Enrolled', (e) => Text(formatDateTime(e.enrolledAt))),
        ],
        rowActions: (e) => [
          EnrolmentStatusMenu(
            enrolment: e,
            enabled: !busy,
            onSelected: (target) => _confirm(context, ref, e, target),
          ),
        ],
      ),
    );
  }

  static StatusTone _tone(EnrolmentStatus status) => switch (status) {
    EnrolmentStatus.active => StatusTone.success,
    EnrolmentStatus.withdrawn => StatusTone.warning,
    EnrolmentStatus.completed => StatusTone.info,
  };

  Future<void> _confirm(
    BuildContext context,
    WidgetRef ref,
    Enrolment enrolment,
    EnrolmentStatus target,
  ) async {
    final toCompleted = target == EnrolmentStatus.completed;
    final message = StudentsAdminStrings.changeStatusMessage(
      enrolment.fullName,
      enrolment.status,
      target,
    );
    final confirmed = await showConfirmDialog(
      context,
      title: StudentsAdminStrings.changeStatusTitle,
      message: toCompleted
          ? '$message ${StudentsAdminStrings.completedWarning}'
          : message,
      destructive: toCompleted,
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final view = View.of(context);
    final direction = Directionality.of(context);
    final provider = changeEnrolmentStatusViewModelProvider(offeringId);
    await ref.read(provider.notifier).change(enrolment, target);
    if (!context.mounted) return;
    if (ref.read(provider).errorMessage != null) return;
    messenger?.showSnackBar(
      const SnackBar(content: Text(StudentsAdminStrings.statusChanged)),
    );
    unawaited(
      SemanticsService.sendAnnouncement(
        view,
        StudentsAdminStrings.statusChanged,
        direction,
      ),
    );
  }
}
