import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../courses/presentation/viewmodels/delete_state.dart';
import '../../director_providers.dart';
import '../../domain/entities/staff.dart';
import 'offering_staff_view_model.dart';

part 'end_staff_assignment_view_model.g.dart';

/// Ends the assignment of a TA or Lecturer (`DELETE /api/offerings/{o}/staff/
/// {userId}/{role}`). A second request while one runs is ignored. On success,
/// and on a `404` (already ended), the staff list reloads.
@riverpod
class EndStaffAssignmentViewModel extends _$EndStaffAssignmentViewModel {
  @override
  DeleteState build(String offeringId) => const DeleteState();

  Future<void> end(String userId, StaffRole role) async {
    if (state.busy) return;
    state = const DeleteState(busy: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(endStaffAssignmentProvider)(
        offeringId,
        userId,
        role,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok():
          state = const DeleteState();
          ref.invalidate(offeringStaffViewModelProvider(offeringId));
        case Err(:final failure):
          state = DeleteState(errorMessage: failure.userMessage);
          if (failure is NotFoundFailure) {
            ref.invalidate(offeringStaffViewModelProvider(offeringId));
          }
      }
    } finally {
      link.close();
    }
  }
}
