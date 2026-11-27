import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/validators.dart';
import '../../assignments_providers.dart';
import '../../domain/assignment_rules.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/entities/assignment_input.dart';
import 'assignment_detail_view_model.dart';
import 'assignments_view_model.dart';

part 'assignment_form_view_model.freezed.dart';
part 'assignment_form_view_model.g.dart';

@freezed
abstract class AssignmentFormState with _$AssignmentFormState {
  const factory AssignmentFormState({
    /// True from the press of Save until the answer. Save is disabled.
    @Default(false) bool submitting,
    String? titleError,
    String? instructionsError,
    String? dueAtError,
    String? maxMarkError,

    /// A general message (403, 404, 429, network, server).
    String? errorMessage,

    /// The saved assignment (`201` or `200`): the dialog closes.
    Assignment? saved,
  }) = _AssignmentFormState;
}

/// Creates (when [assignmentId] is null) or edits (PUT) one assignment of an
/// offering. After a save the list, and for an edit the detail, reload.
@riverpod
class AssignmentFormViewModel extends _$AssignmentFormViewModel {
  @override
  AssignmentFormState build(String offeringId, String? assignmentId) =>
      const AssignmentFormState();

  /// Checks the fields (early feedback only, the server checks again) and
  /// sends them. A second call while a save runs is ignored.
  Future<void> submit({
    required String title,
    required String instructions,
    required DateTime? dueAt,
    required String maxMarkText,
  }) async {
    if (state.submitting) return;
    final cleanTitle = title.trim();
    final cleanInstructions = instructions.trim();
    final titleError =
        Validators.required(cleanTitle, 'Title') ??
        Validators.maxLen(cleanTitle, assignmentTitleMaxLength);
    final instructionsError = Validators.maxLen(
      cleanInstructions,
      assignmentInstructionsMaxLength,
    );
    final dueError = dueAtError(dueAt);
    final markError = Validators.maxMark(maxMarkText);
    if (titleError != null ||
        instructionsError != null ||
        dueError != null ||
        markError != null ||
        dueAt == null) {
      state = state.copyWith(
        titleError: titleError,
        instructionsError: instructionsError,
        dueAtError: dueError,
        maxMarkError: markError,
        errorMessage: null,
        saved: null,
      );
      return;
    }

    final input = AssignmentInput(
      title: cleanTitle,
      instructions: cleanInstructions.isEmpty ? null : cleanInstructions,
      dueAt: dueAt.toUtc(),
      maxMark: double.parse(maxMarkText.trim()),
    );
    state = const AssignmentFormState(submitting: true);
    final link = ref.keepAlive();
    try {
      final id = assignmentId;
      final result = id == null
          ? await ref.read(createAssignmentProvider)(offeringId, input)
          : await ref.read(updateAssignmentProvider)(offeringId, id, input);
      if (!ref.mounted) return;
      switch (result) {
        case Ok(:final value):
          state = AssignmentFormState(saved: value);
          ref.invalidate(assignmentsViewModelProvider(offeringId));
          if (id != null) {
            ref.invalidate(assignmentDetailViewModelProvider(offeringId, id));
          }
        case Err(:final failure):
          state = _failed(failure);
      }
    } finally {
      link.close();
    }
  }

  /// Clears the server error of one field ([field] is `title`,
  /// `instructions`, `dueAt` or `maxMark`) when the user changes that field.
  /// A field that still shows a server error makes `FormState.validate()`
  /// fail, so Save would do nothing.
  void clearFieldError(String field) {
    if (state.submitting) return;
    switch (field) {
      case 'title' when state.titleError != null:
        state = state.copyWith(titleError: null);
      case 'instructions' when state.instructionsError != null:
        state = state.copyWith(instructionsError: null);
      case 'dueAt' when state.dueAtError != null:
        state = state.copyWith(dueAtError: null);
      case 'maxMark' when state.maxMarkError != null:
        state = state.copyWith(maxMarkError: null);
    }
  }

  AssignmentFormState _failed(Failure failure) {
    String? title;
    String? instructions;
    String? due;
    String? mark;
    if (failure is ValidationFailure) {
      title = messageFor(failure, 'title');
      instructions = messageFor(failure, 'instructions');
      due = messageFor(failure, 'dueAt');
      mark = messageFor(failure, 'maxMark');
    }
    final hasField =
        title != null || instructions != null || due != null || mark != null;
    return AssignmentFormState(
      titleError: title,
      instructionsError: instructions,
      dueAtError: due,
      maxMarkError: mark,
      errorMessage: hasField ? null : failure.userMessage,
    );
  }
}
