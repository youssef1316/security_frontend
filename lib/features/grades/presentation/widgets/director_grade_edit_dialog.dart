import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../assignments/assignments_strings.dart';
import '../../../submissions/domain/entities/staff_submission.dart';
import '../../domain/entities/submission_grade.dart';
import '../../domain/grade_rules.dart';
import '../../grades_strings.dart';
import '../viewmodels/director_grade_edit_view_model.dart';

/// Opens the Course Director's grade editor for one PUBLISHED submission.
/// [maxMark] is the assignment's maximum. The table opens it only for a
/// published row, and only for the Course Director of the offering.
Future<void> showDirectorGradeEditDialog(
  BuildContext context, {
  required String offeringId,
  required String assignmentId,
  required StaffSubmission submission,
  required double maxMark,
}) => showDialog<void>(
  context: context,
  builder: (context) => DirectorGradeEditDialog(
    offeringId: offeringId,
    assignmentId: assignmentId,
    submission: submission,
    maxMark: maxMark,
  ),
);

/// Mark (decimal keyboard, 0 up to the maximum, 2 decimals) and feedback
/// (empty means "remove the feedback"). Only the fields that changed are sent,
/// with the grade's `etag` as `If-Match`. Save is disabled while the request
/// runs. The dialog closes on success, and when the grade turned out to be out
/// of date (the table is reloaded and a message says so).
class DirectorGradeEditDialog extends ConsumerStatefulWidget {
  const DirectorGradeEditDialog({
    super.key,
    required this.offeringId,
    required this.assignmentId,
    required this.submission,
    required this.maxMark,
  });

  final String offeringId;
  final String assignmentId;

  /// A submission with a published grade (the table checks this).
  final StaffSubmission submission;
  final double maxMark;

  @override
  ConsumerState<DirectorGradeEditDialog> createState() =>
      _DirectorGradeEditDialogState();
}

class _DirectorGradeEditDialogState
    extends ConsumerState<DirectorGradeEditDialog> {
  late final TextEditingController _mark;
  late final TextEditingController _feedback;
  late final SubmissionGrade _original;

  DirectorGradeEditViewModelProvider get _provider =>
      directorGradeEditViewModelProvider(
        widget.offeringId,
        widget.assignmentId,
        widget.submission.id,
      );

  @override
  void initState() {
    super.initState();
    _original = widget.submission.grade!;
    _mark = TextEditingController(text: formatMark(_original.mark));
    _feedback = TextEditingController(text: _original.feedback ?? '');
  }

  @override
  void dispose() {
    _mark.dispose();
    _feedback.dispose();
    super.dispose();
  }

  void _save() {
    unawaited(
      ref
          .read(_provider.notifier)
          .save(
            markText: _mark.text,
            feedbackText: _feedback.text,
            original: _original,
            maxMark: widget.maxMark,
          ),
    );
  }

  void _close(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final view = View.of(context);
    final direction = Directionality.of(context);
    Navigator.of(context).pop();
    messenger?.showSnackBar(SnackBar(content: Text(message)));
    unawaited(SemanticsService.sendAnnouncement(view, message, direction));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    ref.listen(_provider, (previous, next) {
      if (next.saved != null && previous?.saved == null) {
        _close(context, GradesStrings.gradeUpdated);
      } else if (next.reloaded && !(previous?.reloaded ?? false)) {
        _close(context, next.errorMessage ?? GradesStrings.nothingChanged);
      }
    });
    final busy = state.saving;
    final submission = widget.submission;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        // The student's name is server text: `Text` only.
        title: Text(
          '${GradesStrings.editPublishedTitle}: ${submission.studentName}',
        ),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: FocusTraversalGroup(
              child: Form(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Attempt ${submission.attemptNo} · '
                      '${submission.originalFilename}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _mark,
                      enabled: !busy,
                      maxLength: 6,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      forceErrorText: state.markError,
                      decoration: InputDecoration(
                        labelText: GradesStrings.markLabel,
                        helperText: 'Out of ${formatMark(widget.maxMark)}',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _feedback,
                      enabled: !busy,
                      minLines: 3,
                      maxLines: 8,
                      maxLength: gradeFeedbackMaxLength,
                      keyboardType: TextInputType.multiline,
                      forceErrorText: state.feedbackError,
                      decoration: const InputDecoration(
                        labelText: GradesStrings.feedbackEditLabel,
                        helperText: GradesStrings.clearFeedbackHelp,
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (state.errorMessage != null) ...[
                      const SizedBox(height: 12),
                      ErrorText(state.errorMessage!),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(context).pop(),
            child: const Text(GradesStrings.cancel),
          ),
          FilledButton(
            onPressed: busy ? null : _save,
            child: Text(busy ? GradesStrings.saving : GradesStrings.save),
          ),
        ],
      ),
    );
  }
}
