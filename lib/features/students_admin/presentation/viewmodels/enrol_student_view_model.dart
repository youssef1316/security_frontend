import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/student_lookup_entry.dart';
import '../../students_admin_providers.dart';
import '../../students_admin_strings.dart';
import 'offering_enrolments_view_model.dart';

part 'enrol_student_view_model.freezed.dart';
part 'enrol_student_view_model.g.dart';

@freezed
abstract class EnrolStudentState with _$EnrolStudentState {
  const factory EnrolStudentState({
    /// The person picked from the search results.
    StudentLookupEntry? selected,

    /// True from the press of Enrol until the answer. Enrol is disabled.
    @Default(false) bool submitting,
    String? selectionError,

    /// A fixed message (404, 409, 429, network, server).
    String? errorMessage,

    /// True after `201`: the dialog closes and the list reloads.
    @Default(false) bool enrolled,
  }) = _EnrolStudentState;
}

/// Enrols one student on one offering (`POST /api/students-admin/offerings/
/// {offeringId}/enrolments` with exactly `{studentId}`). The person comes from
/// the student lookup.
@riverpod
class EnrolStudentViewModel extends _$EnrolStudentViewModel {
  @override
  EnrolStudentState build(String offeringId) => const EnrolStudentState();

  void select(StudentLookupEntry entry) {
    if (state.submitting) return;
    state = state.copyWith(
      selected: entry,
      selectionError: null,
      errorMessage: null,
    );
  }

  /// Sends `{studentId}` for the picked person. A second call while a request
  /// runs is ignored.
  Future<void> submit() async {
    if (state.submitting) return;
    final selected = state.selected;
    if (selected == null) {
      state = state.copyWith(
        selectionError: StudentsAdminStrings.chooseStudent,
        errorMessage: null,
      );
      return;
    }
    state = EnrolStudentState(selected: selected, submitting: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(enrolStudentProvider)(
        offeringId,
        selected.id,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok():
          state = EnrolStudentState(selected: selected, enrolled: true);
          final list = offeringEnrolmentsViewModelProvider(offeringId);
          if (ref.exists(list)) unawaited(ref.read(list.notifier).reload());
        case Err(:final failure):
          state = EnrolStudentState(
            selected: selected,
            errorMessage: studentsAdminMessage(failure),
          );
      }
    } finally {
      link.close();
    }
  }
}
