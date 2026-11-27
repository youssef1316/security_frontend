import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/enrolment.dart';
import '../../domain/entities/enrolment_status.dart';
import '../../students_admin_providers.dart';
import '../../students_admin_strings.dart';
import 'offering_enrolments_view_model.dart';

part 'change_enrolment_status_view_model.freezed.dart';
part 'change_enrolment_status_view_model.g.dart';

@freezed
abstract class ChangeEnrolmentStatusState with _$ChangeEnrolmentStatusState {
  const factory ChangeEnrolmentStatusState({
    /// True from the confirm until the answer. Every change menu waits.
    @Default(false) bool busy,

    /// A fixed message when the change failed.
    String? errorMessage,
  }) = _ChangeEnrolmentStatusState;
}

/// Changes the status of one enrolment (`PATCH /api/students-admin/
/// enrolments/{id}` with exactly `{status}`). Only the moves D11 allows are
/// sent. A second request while one runs is ignored. On success, and on `404`
/// or `409` (the row is out of date), the enrolments list reloads.
@riverpod
class ChangeEnrolmentStatusViewModel extends _$ChangeEnrolmentStatusViewModel {
  @override
  ChangeEnrolmentStatusState build(String offeringId) =>
      const ChangeEnrolmentStatusState();

  Future<void> change(Enrolment enrolment, EnrolmentStatus target) async {
    if (state.busy) return;
    if (!enrolment.status.allowedTargets.contains(target)) {
      // The menu never offers this move. The server would answer 409.
      state = ChangeEnrolmentStatusState(
        errorMessage: codeMessages['enrolment.invalid_transition'],
      );
      return;
    }
    state = const ChangeEnrolmentStatusState(busy: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(changeEnrolmentStatusProvider)(
        enrolment.id,
        target,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok():
          state = const ChangeEnrolmentStatusState();
          _reload();
        case Err(:final failure):
          state = ChangeEnrolmentStatusState(
            errorMessage: studentsAdminMessage(failure),
          );
          if (failure is NotFoundFailure || failure is ConflictFailure) {
            _reload();
          }
      }
    } finally {
      link.close();
    }
  }

  void _reload() {
    final list = offeringEnrolmentsViewModelProvider(offeringId);
    if (ref.exists(list)) unawaited(ref.read(list.notifier).reload());
  }
}
