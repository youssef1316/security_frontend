import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../assignments/assignments_strings.dart';
import '../../../submissions/domain/entities/staff_submission.dart';
import '../../domain/grade_rules.dart';
import '../../grades_strings.dart';
import '../viewmodels/grade_editor_view_model.dart';
import '../../../../core/validation/validators.dart';

/// Opens the grade editor for one submission. [maxMark] is the assignment's
/// maximum. The page opens it only for a submission with no grade or a draft,
/// and only for a TA or Lecturer.
Future<void> showGradeEditorDialog(
  BuildContext context, {
  required String offeringId,
  required String assignmentId,
  required StaffSubmission submission,
  required double maxMark,
}) => showDialog<void>(
  context: context,
  builder: (context) => GradeEditorDialog(
    offeringId: offeringId,
    assignmentId: assignmentId,
    submission: submission,
    maxMark: maxMark,
  ),
);

/// Mark (decimal keyboard, 0 up to the maximum, 2 decimals) and feedback
/// (optional, many lines). Save is disabled while the request runs. The dialog
/// closes on success, and when the grade turns out to be published already.
class GradeEditorDialog extends ConsumerStatefulWidget {
  const GradeEditorDialog({
    super.key,
    required this.offeringId,
    required this.assignmentId,
    required this.submission,
    required this.maxMark,
  });

  final String offeringId;
  final String assignmentId;
  final StaffSubmission submission;
  final double maxMark;

  @override
  ConsumerState<GradeEditorDialog> createState() => _GradeEditorDialogState();
}

class _GradeEditorDialogState extends ConsumerState<GradeEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _mark;
  late final TextEditingController _feedback;

  GradeEditorViewModelProvider get _provider => gradeEditorViewModelProvider(
    widget.offeringId,
    widget.assignmentId,
    widget.submission.id,
  );

  @override
  void initState() {
    super.initState();
    final grade = widget.submission.grade;
    _mark = TextEditingController(
      text: grade == null ? '' : formatMark(grade.mark),
    );
    _feedback = TextEditingController(text: grade?.feedback ?? '');
  }

  @override
  void dispose() {
    _mark.dispose();
    _feedback.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      ref
          .read(_provider.notifier)
          .save(
            markText: _mark.text,
            feedbackText: _feedback.text,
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
        _close(context, GradesStrings.saved);
      } else if (next.locked && !(previous?.locked ?? false)) {
        _close(context, next.errorMessage ?? GradesStrings.publishedLocked);
      }
    });
    final busy = state.saving;
    final submission = widget.submission;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        // The student's name is server text: `Text` only.
        title: Text('${GradesStrings.grade}: ${submission.studentName}'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: FocusTraversalGroup(
              child: Form(
                key: _formKey,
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
                      onChanged: (_) =>
                          ref.read(_provider.notifier).clearFieldError('mark'),
                      decoration: InputDecoration(
                        labelText: GradesStrings.markLabel,
                        helperText: 'Out of ${formatMark(widget.maxMark)}',
                      ),
                      validator: (v) => Validators.mark(v, max: widget.maxMark),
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
                      onChanged: (_) => ref
                          .read(_provider.notifier)
                          .clearFieldError('feedback'),
                      decoration: const InputDecoration(
                        labelText: GradesStrings.feedbackLabel,
                        alignLabelWithHint: true,
                      ),
                      validator: (v) =>
                          Validators.maxLen(v?.trim(), gradeFeedbackMaxLength),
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
