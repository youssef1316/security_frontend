import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/confirm_dialog.dart';
import '../../../../core/ui/widgets/file_pick_field.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../../assignments/assignments_strings.dart';
import '../../../courses/presentation/widgets/file_download_button.dart';
import '../../../courses/presentation/widgets/hash_text.dart';
import '../../../courses/presentation/widgets/offering_shell.dart';
import '../../../grades/domain/entities/submission_grade.dart';
import '../../../grades/grades_strings.dart';
import '../../../grades/presentation/viewmodels/grade_publish_view_model.dart';
import '../../../grades/presentation/widgets/director_grade_edit_dialog.dart';
import '../../../grades/presentation/widgets/grade_editor_dialog.dart';
import '../../domain/entities/staff_submission.dart';
import '../../submissions_strings.dart';
import '../viewmodels/assignment_submissions_view_model.dart';

/// The paged table of the submissions of one assignment, with their grades.
///
/// What each row offers depends on the role on this offering:
/// - everyone who can open the page: Download;
/// - TA and Lecturer: the grade editor, only when the submission has no grade
///   or a draft. A published grade is read-only for them (a note says so);
/// - Lecturer only: Publish on a draft row;
/// - Course Director of the offering: Download on every row, and "Edit grade"
///   only on a PUBLISHED row (with `If-Match`). A draft or ungraded row has no
///   action and a note. Never a draft editor, never Publish.
///
/// A TA never gets a Publish button: it is not in the tree.
class StaffSubmissionsTable extends ConsumerWidget {
  const StaffSubmissionsTable({
    super.key,
    required this.offering,
    required this.assignmentId,
    required this.maxMark,
  });

  final OfferingContext offering;
  final String assignmentId;

  /// The assignment's maximum mark (the grades carry none).
  final double maxMark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offeringId = offering.offeringId;
    final provider = assignmentSubmissionsViewModelProvider(
      offeringId,
      assignmentId,
    );
    final submissions = ref.watch(provider);
    final canGrade = offering.isStaff;
    final canPublish = offering.isLecturer;
    final director = offering.isDirector;
    return AsyncValueView<Paged<StaffSubmission>>(
      value: submissions,
      onRetry: () => ref.invalidate(provider),
      data: (page) => PagedTable<StaffSubmission>(
        emptyText: SubmissionsStrings.noStaffSubmissions,
        page: page,
        onPageChanged: (p) => ref.read(provider.notifier).goToPage(p),
        columns: [
          PagedColumn(
            'Student',
            (s) => ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Text(s.studentName),
            ),
          ),
          PagedColumn(
            'University ID',
            (s) => Text(s.studentUniversityId ?? '–'),
          ),
          PagedColumn('Attempt', (s) => Text('${s.attemptNo}'), numeric: true),
          PagedColumn(
            'File',
            (s) => ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Text(s.originalFilename),
            ),
          ),
          PagedColumn(
            'Size',
            (s) => Text(formatFileSize(s.sizeBytes)),
            numeric: true,
          ),
          PagedColumn('Submitted', (s) => Text(formatDateTime(s.submittedAt))),
          PagedColumn(
            'Timing',
            (s) => s.isLate
                ? const StatusChip(
                    SubmissionsStrings.lateLabel,
                    tone: StatusTone.warning,
                  )
                : const Text(SubmissionsStrings.onTime),
          ),
          PagedColumn('SHA-256', (s) => HashText(s.sha256)),
          PagedColumn('Grade', (s) => _GradeChip(grade: s.grade)),
          PagedColumn(
            'Mark',
            (s) => Text(
              s.grade == null
                  ? '–'
                  : '${formatMark(s.grade!.mark)} / ${formatMark(maxMark)}',
            ),
            numeric: true,
          ),
        ],
        rowActions: (s) {
          final grade = s.grade;
          final editable = grade == null || grade.isDraft;
          return [
            FileDownloadButton(
              fileLabel: s.originalFilename,
              pathBuilder: () => ApiPaths.submissionDownload(offeringId, s.id),
            ),
            if (canGrade && editable)
              TextButton.icon(
                onPressed: () => unawaited(
                  showGradeEditorDialog(
                    context,
                    offeringId: offeringId,
                    assignmentId: assignmentId,
                    submission: s,
                    maxMark: maxMark,
                  ),
                ),
                icon: const Icon(Icons.edit_note),
                label: Text(
                  grade == null ? GradesStrings.grade : GradesStrings.editGrade,
                ),
              ),
            if (canGrade && grade != null && grade.isPublished)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 240),
                child: Text(
                  GradesStrings.publishedLocked,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (canPublish && grade != null && grade.isDraft)
              _PublishButton(
                offeringId: offeringId,
                assignmentId: assignmentId,
                submissionId: s.id,
              ),
            // Course Director: published rows only.
            if (director && grade != null && grade.isPublished)
              TextButton.icon(
                onPressed: () => unawaited(
                  showDirectorGradeEditDialog(
                    context,
                    offeringId: offeringId,
                    assignmentId: assignmentId,
                    submission: s,
                    maxMark: maxMark,
                  ),
                ),
                icon: const Icon(Icons.edit_note),
                label: const Text(GradesStrings.editGrade),
              ),
            if (director && (grade == null || grade.isDraft))
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 240),
                child: Text(
                  GradesStrings.onlyPublishedEditable,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ];
        },
      ),
    );
  }
}

class _GradeChip extends StatelessWidget {
  const _GradeChip({required this.grade});

  final SubmissionGrade? grade;

  @override
  Widget build(BuildContext context) {
    final g = grade;
    if (g == null) return const StatusChip(GradesStrings.notGraded);
    return g.isPublished
        ? const StatusChip(
            GradesStrings.statusPublished,
            tone: StatusTone.success,
          )
        : const StatusChip(GradesStrings.statusDraft, tone: StatusTone.warning);
  }
}

/// The per-row Publish button. Only built for a Lecturer on a draft row.
class _PublishButton extends ConsumerWidget {
  const _PublishButton({
    required this.offeringId,
    required this.assignmentId,
    required this.submissionId,
  });

  final String offeringId;
  final String assignmentId;
  final String submissionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = gradePublishViewModelProvider(offeringId, assignmentId);
    final busy = ref.watch(provider.select((s) => s.busy));
    return FilledButton.tonalIcon(
      onPressed: busy
          ? null
          : () async {
              final confirmed = await showConfirmDialog(
                context,
                title: GradesStrings.publishTitle,
                message: GradesStrings.publishMessage,
                confirmLabel: GradesStrings.publish,
              );
              if (!confirmed || !context.mounted) return;
              await ref.read(provider.notifier).publishOne(submissionId);
            },
      icon: const Icon(Icons.publish),
      label: const Text(GradesStrings.publish),
    );
  }
}

/// "Publish all drafts" for a Lecturer, and the listener that shows the
/// result of every publish (a SnackBar and a screen reader announcement). The
/// page builds this only for a Lecturer.
class LecturerPublishBar extends ConsumerWidget {
  const LecturerPublishBar({
    super.key,
    required this.offeringId,
    required this.assignmentId,
  });

  final String offeringId;
  final String assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final publish = gradePublishViewModelProvider(offeringId, assignmentId);
    final countProvider = draftCountViewModelProvider(offeringId, assignmentId);
    final busy = ref.watch(publish.select((s) => s.busy));
    final count = ref.watch(countProvider);
    ref.listen(publish.select((s) => s.messageId), (previous, next) {
      final message = ref.read(publish).message;
      if (message == null) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          message,
          Directionality.of(context),
        ),
      );
    });
    final drafts = count.value?.count;
    // Disabled while the count is unknown, 0, or a publish runs.
    final enabled = !busy && !count.isLoading && drafts != null && drafts > 0;
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: enabled
                ? () => _publishAll(context, ref, publish, countProvider)
                : null,
            icon: const Icon(Icons.publish),
            label: const Text(GradesStrings.publishAll),
          ),
          if (count.hasError)
            TextButton(
              onPressed: () => ref.invalidate(countProvider),
              child: const Text(GradesStrings.countAgain),
            ),
        ],
      ),
    );
  }

  Future<void> _publishAll(
    BuildContext context,
    WidgetRef ref,
    GradePublishViewModelProvider publish,
    DraftCountViewModelProvider countProvider,
  ) async {
    // Count again right before asking, so the dialog states the real number.
    final count = await ref.read(countProvider.notifier).recount();
    if (!context.mounted) return;
    if (count == null) return;
    if (count.count == 0) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(const SnackBar(content: Text(GradesStrings.noDrafts)));
      return;
    }
    final confirmed = await showConfirmDialog(
      context,
      title: GradesStrings.publishAllTitle,
      message: GradesStrings.publishAllMessage(
        count.count,
        atLeast: count.atLeast,
      ),
      confirmLabel: GradesStrings.publish,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(publish.notifier).publishAll();
  }
}
