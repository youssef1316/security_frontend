import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../courses/presentation/viewmodels/delete_state.dart';
import '../../announcements_providers.dart';
import 'offering_announcements_view_model.dart';

part 'delete_announcement_view_model.g.dart';

/// Soft-deletes announcements of one offering (staff only). A second delete
/// while one runs is ignored. On success, and on a `404`, the list reloads.
@riverpod
class DeleteAnnouncementViewModel extends _$DeleteAnnouncementViewModel {
  @override
  DeleteState build(String offeringId) => const DeleteState();

  Future<void> delete(String announcementId) async {
    if (state.busy) return;
    state = const DeleteState(busy: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(deleteOfferingAnnouncementProvider)(
        offeringId,
        announcementId,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok():
          state = const DeleteState();
          ref.invalidate(offeringAnnouncementsViewModelProvider(offeringId));
        case Err(:final failure):
          state = DeleteState(errorMessage: failure.userMessage);
          if (failure is NotFoundFailure) {
            ref.invalidate(offeringAnnouncementsViewModelProvider(offeringId));
          }
      }
    } finally {
      link.close();
    }
  }
}
