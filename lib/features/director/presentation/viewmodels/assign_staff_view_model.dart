import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../assignments/assignments_providers.dart';
import '../../director_providers.dart';
import '../../director_strings.dart';
import '../../domain/entities/staff.dart';
import 'offering_staff_view_model.dart';

part 'assign_staff_view_model.freezed.dart';
part 'assign_staff_view_model.g.dart';

@freezed
abstract class AssignStaffState with _$AssignStaffState {
  const factory AssignStaffState({
    @Default(StaffRole.ta) StaffRole role,

    /// The person picked from the search results.
    StaffDirectoryEntry? selected,

    /// True from the press of Assign until the answer. Assign is disabled.
    @Default(false) bool submitting,
    String? selectionError,
    String? validUntilError,

    /// A general message (403, 404, 409, 429, network, server).
    String? errorMessage,

    /// True after `201`: the dialog closes and the staff list reloads.
    @Default(false) bool assigned,
  }) = _AssignStaffState;
}

/// Assigns a TA or Lecturer to one directed offering (`POST /api/offerings/
/// {offeringId}/staff`). The person comes from the staff directory search.
@riverpod
class AssignStaffViewModel extends _$AssignStaffViewModel {
  @override
  AssignStaffState build(String offeringId) => const AssignStaffState();

  /// Changing the role clears the person: the directory is searched per role.
  void setRole(StaffRole role) {
    if (state.submitting || role == state.role) return;
    state = AssignStaffState(role: role);
  }

  void select(StaffDirectoryEntry entry) {
    if (state.submitting) return;
    state = state.copyWith(
      selected: entry,
      selectionError: null,
      errorMessage: null,
    );
  }

  /// Checks the person and the end time (early feedback only, the server
  /// checks again) and sends `{userId, role, validUntil}`. [validUntil] is a
  /// local time or null. A second call while a request runs is ignored.
  Future<void> submit({DateTime? validUntil}) async {
    if (state.submitting) return;
    final selected = state.selected;
    final now = ref.read(clockProvider)();
    final selectionError = selected == null
        ? DirectorStrings.choosePerson
        : null;
    final untilError = validUntil != null && !validUntil.isAfter(now)
        ? DirectorStrings.validUntilFuture
        : null;
    if (selected == null || untilError != null) {
      state = state.copyWith(
        selectionError: selectionError,
        validUntilError: untilError,
        errorMessage: null,
      );
      return;
    }
    final role = state.role;
    final input = StaffAssignmentInput(
      userId: selected.id,
      role: role,
      validUntil: validUntil?.toUtc(),
    );
    state = AssignStaffState(role: role, selected: selected, submitting: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(assignStaffProvider)(offeringId, input);
      if (!ref.mounted) return;
      switch (result) {
        case Ok():
          state = AssignStaffState(
            role: role,
            selected: selected,
            assigned: true,
          );
          ref.invalidate(offeringStaffViewModelProvider(offeringId));
        case Err(:final failure):
          state = _failed(failure, role, selected);
      }
    } finally {
      link.close();
    }
  }

  AssignStaffState _failed(
    Failure failure,
    StaffRole role,
    StaffDirectoryEntry selected,
  ) {
    String? message;
    String? until;
    switch (failure) {
      case ConflictFailure(:final code):
        // `staff.self_grading` has its own message. Any other 409 is
        // "already assigned".
        message = code == 'staff.self_grading'
            ? failure.userMessage
            : DirectorStrings.alreadyAssigned;
      case NotFoundFailure():
        message = DirectorStrings.cannotBeAssigned;
      case ValidationFailure():
        until = messageFor(failure, 'validUntil');
        message = until == null ? failure.userMessage : null;
      default:
        message = failure.userMessage;
    }
    return AssignStaffState(
      role: role,
      selected: selected,
      validUntilError: until,
      errorMessage: message,
    );
  }
}
