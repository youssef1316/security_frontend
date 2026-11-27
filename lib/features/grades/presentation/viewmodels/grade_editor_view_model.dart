import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/validators.dart';
import '../../../assignments/assignments_strings.dart';
import '../../../submissions/presentation/viewmodels/assignment_submissions_view_model.dart';
import '../../domain/entities/grade_input.dart';
import '../../domain/entities/submission_grade.dart';
import '../../domain/grade_rules.dart';
import '../../grades_providers.dart';
import '../../grades_strings.dart';

part 'grade_editor_view_model.freezed.dart';
part 'grade_editor_view_model.g.dart';

@freezed
abstract class GradeEditorState with _$GradeEditorState {
  const factory GradeEditorState({
    /// True from the press of Save until the answer. Save is disabled.
    @Default(false) bool saving,
    String? markError,
    String? feedbackError,

    /// A general message (403, 404, 429, network, server, and the locked
    /// message).
    String? errorMessage,

    /// The saved draft (`200`): the editor closes.
    SubmissionGrade? saved,

    /// The grade was published meanwhile (`409 grade.published_locked`): the
    /// editor closes, the message is [errorMessage] and the table reloads.
    @Default(false) bool locked,
  }) = _GradeEditorState;
}

/// Saves the draft grade of one submission (TA and Lecturer). The editor opens
/// only for a submission with no grade or a draft; the server still answers
/// `409 grade.published_locked` for a grade that was published meanwhile.
@riverpod
class GradeEditorViewModel extends _$GradeEditorViewModel {
  @override
  GradeEditorState build(
    String offeringId,
    String assignmentId,
    String submissionId,
  ) => const GradeEditorState();

  /// Checks the fields (early feedback only, the server checks again) and
  /// saves `{mark, feedback}`. [maxMark] is the assignment's maximum. A second
  /// call while a save runs is ignored.
  Future<void> save({
    required String markText,
    required String feedbackText,
    required double maxMark,
  }) async {
    if (state.saving) return;
    final feedback = feedbackText.trim();
    final markError = Validators.mark(markText, max: maxMark);
    final feedbackError = Validators.maxLen(feedback, gradeFeedbackMaxLength);
    if (markError != null || feedbackError != null) {
      state = state.copyWith(
        markError: markError,
        feedbackError: feedbackError,
        errorMessage: null,
        saved: null,
        locked: false,
      );
      return;
    }
    final input = GradeInput(
      mark: double.parse(markText.trim()),
      feedback: feedback.isEmpty ? null : feedback,
    );
    state = const GradeEditorState(saving: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(saveGradeDraftProvider)(
        offeringId,
        submissionId,
        input,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok(:final value):
          state = GradeEditorState(saved: value);
          reloadSubmissions(ref, offeringId, assignmentId);
        case Err(:final failure):
          state = _failed(failure, maxMark);
      }
    } finally {
      link.close();
    }
  }

  /// Clears the server error of one field ([field] is `mark` or `feedback`)
  /// when the user changes that field. A field that still shows a server error
  /// makes `FormState.validate()` fail, so Save would do nothing.
  void clearFieldError(String field) {
    if (state.saving) return;
    switch (field) {
      case 'mark' when state.markError != null:
        state = state.copyWith(markError: null);
      case 'feedback' when state.feedbackError != null:
        state = state.copyWith(feedbackError: null);
    }
  }

  GradeEditorState _failed(Failure failure, double maxMark) {
    if (failure is ConflictFailure &&
        failure.code == 'grade.published_locked') {
      reloadSubmissions(ref, offeringId, assignmentId);
      return GradeEditorState(locked: true, errorMessage: failure.userMessage);
    }
    if (failure is NotFoundFailure) {
      reloadSubmissions(ref, offeringId, assignmentId);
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
    return GradeEditorState(
      markError: mark,
      feedbackError: feedback,
      errorMessage: hasField ? null : failure.userMessage,
    );
  }
}
