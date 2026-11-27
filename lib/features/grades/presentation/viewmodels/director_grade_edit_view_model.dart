import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/validators.dart';
import '../../../assignments/assignments_strings.dart';
import '../../../submissions/presentation/viewmodels/assignment_submissions_view_model.dart';
import '../../domain/entities/grade_edit.dart';
import '../../domain/entities/submission_grade.dart';
import '../../domain/grade_rules.dart';
import '../../grades_providers.dart';
import '../../grades_strings.dart';

part 'director_grade_edit_view_model.freezed.dart';
part 'director_grade_edit_view_model.g.dart';

@freezed
abstract class DirectorGradeEditState with _$DirectorGradeEditState {
  const factory DirectorGradeEditState({
    /// True from the press of Save until the answer. Save is disabled.
    @Default(false) bool saving,
    String? markError,
    String? feedbackError,

    /// A general message (403, 429, network, server, nothing changed, and the
    /// message of a stale grade).
    String? errorMessage,

    /// The edited grade with its NEW etag (`200`): the editor closes.
    SubmissionGrade? saved,

    /// The grade on screen is out of date (`409 grade.version_conflict`,
    /// `428`, `409 grade.not_published`, `404`): the table was reloaded, the
    /// editor closes and [errorMessage] says why.
    @Default(false) bool reloaded,
  }) = _DirectorGradeEditState;
}

/// Edits a PUBLISHED grade as the Course Director (`PATCH` with `If-Match`).
/// Only the fields that changed are sent. The table only opens the editor for
/// a published row; the server still answers `409 grade.not_published` for a
/// grade that is a draft.
@riverpod
class DirectorGradeEditViewModel extends _$DirectorGradeEditViewModel {
  @override
  DirectorGradeEditState build(
    String offeringId,
    String assignmentId,
    String submissionId,
  ) => const DirectorGradeEditState();

  /// Checks the fields (early feedback only, the server checks again), works
  /// out what changed against [original] and sends it with
  /// `If-Match: original.etag`. [maxMark] is the assignment's maximum. A
  /// second call while a save runs is ignored.
  Future<void> save({
    required String markText,
    required String feedbackText,
    required SubmissionGrade original,
    required double maxMark,
  }) async {
    if (state.saving) return;
    final feedback = feedbackText.trim();
    final markError = Validators.mark(markText, max: maxMark);
    final feedbackError = Validators.maxLen(feedback, gradeFeedbackMaxLength);
    if (markError != null || feedbackError != null) {
      state = DirectorGradeEditState(
        markError: markError,
        feedbackError: feedbackError,
      );
      return;
    }
    final mark = double.parse(markText.trim());
    final markChanged = (mark * 100).round() != (original.mark * 100).round();
    final feedbackChanged = feedback != (original.feedback ?? '').trim();
    if (!markChanged && !feedbackChanged) {
      state = const DirectorGradeEditState(
        errorMessage: GradesStrings.nothingChanged,
      );
      return;
    }
    // An empty feedback is sent as "" (it clears the feedback). A field that
    // did not change is left out.
    final edit = GradeEdit(
      mark: markChanged ? mark : null,
      feedback: feedbackChanged ? feedback : null,
    );
    state = const DirectorGradeEditState(saving: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(editPublishedGradeProvider)(
        offeringId,
        submissionId,
        etag: original.etag,
        edit: edit,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok(:final value):
          state = DirectorGradeEditState(saved: value);
          final table = assignmentSubmissionsViewModelProvider(
            offeringId,
            assignmentId,
          );
          if (ref.exists(table)) {
            ref.read(table.notifier).replaceGrade(value);
          }
        case Err(:final failure):
          state = _failed(failure, maxMark);
      }
    } finally {
      link.close();
    }
  }

  DirectorGradeEditState _failed(Failure failure, double maxMark) {
    final stale =
        failure is ConflictFailure ||
        failure is PreconditionRequiredFailure ||
        failure is NotFoundFailure ||
        (failure is ValidationFailure &&
            failure.fieldErrors.containsKey('ifMatch'));
    if (stale) {
      reloadSubmissions(ref, offeringId, assignmentId);
      return DirectorGradeEditState(
        reloaded: true,
        errorMessage: failure is ValidationFailure
            ? preconditionRequiredMessage
            : failure.userMessage,
      );
    }
    String? mark;
    String? feedback;
    if (failure is ValidationFailure) {
      mark =
          messageFor(failure, 'mark') ??
          switch (failure.code) {
            'grade.mark_out_of_range' => GradesStrings.markRange(
              formatMark(maxMark),
            ),
            'grade.mark_precision' => GradesStrings.markPrecision,
            _ => null,
          };
      feedback = messageFor(failure, 'feedback');
    }
    final hasField = mark != null || feedback != null;
    return DirectorGradeEditState(
      markError: mark,
      feedbackError: feedback,
      errorMessage: hasField ? null : failure.userMessage,
    );
  }
}
