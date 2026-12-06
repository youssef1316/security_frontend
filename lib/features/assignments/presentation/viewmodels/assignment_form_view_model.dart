import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/validators.dart';
import '../../assignments_providers.dart';
import '../../assignments_strings.dart';
import '../../domain/assignment_rules.dart';
import '../../domain/assignment_weights.dart';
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
    String? weightError,
    String? weekError,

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
    bool isGraded = false,
    String weightText = '',
    int? weekNumber,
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
    // The weight of the other graded assignments is known when the list is
    // loaded. When it is not, the server decides (`422`).
    final others = ref.read(assignmentsViewModelProvider(offeringId)).value;
    final weightError = isGraded
        ? Validators.weightPercent(
            weightText,
            remaining: others == null
                ? null
                : remainingWeight(others, excludeId: assignmentId),
          )
        : null;
    if (titleError != null ||
        instructionsError != null ||
        dueError != null ||
        markError != null ||
        weightError != null ||
        dueAt == null) {
      state = state.copyWith(
        titleError: titleError,
        instructionsError: instructionsError,
        dueAtError: dueError,
        maxMarkError: markError,
        weightError: weightError,
        weekError: null,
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
      isGraded: isGraded,
      weightPercent: isGraded ? double.parse(weightText.trim()) : null,
      weekNumber: weekNumber,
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
  /// `instructions`, `dueAt`, `maxMark` or `weight`) when the user changes that field.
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
      case 'weight' when state.weightError != null:
        state = state.copyWith(weightError: null);
    }
  }

  AssignmentFormState _failed(Failure failure) {
    String? title;
    String? instructions;
    String? due;
    String? mark;
    String? weight;
    String? week;
    String? general;
    if (failure is ValidationFailure) {
      title = messageFor(failure, 'title');
      instructions = messageFor(failure, 'instructions');
      due = messageFor(failure, 'dueAt');
      mark = messageFor(failure, 'maxMark');
      weight = messageFor(failure, 'weightPercent');
      week = messageFor(failure, 'weekNumber');
      // 422: the graded weights would add up to more than 100%. It belongs
      // under the weight field.
      if (failure.code == 'assignment.weight_exceeds_total') {
        weight = failure.userMessage;
      }
    } else if (failure is ConflictFailure) {
      // 409: graded or weight changed after grades were published.
      general = AssignmentsStrings.weightLocked;
    }
    final hasField =
        title != null ||
        instructions != null ||
        due != null ||
        mark != null ||
        weight != null ||
        week != null;
    return AssignmentFormState(
      titleError: title,
      instructionsError: instructions,
      dueAtError: due,
      maxMarkError: mark,
      weightError: weight,
      weekError: week,
      errorMessage: hasField ? null : (general ?? failure.userMessage),
    );
  }
}
