import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../courses/presentation/viewmodels/delete_state.dart';
import '../../announcements_providers.dart';
import 'global_announcements_view_model.dart';

part 'delete_global_announcement_view_model.g.dart';

/// Soft-deletes global announcements (System Admin only). A second delete
/// while one runs is ignored. On success, and on a `404`, both global lists
/// load again.
@riverpod
class DeleteGlobalAnnouncementViewModel
    extends _$DeleteGlobalAnnouncementViewModel {
  @override
  DeleteState build() => const DeleteState();

  Future<void> delete(String announcementId) async {
    if (state.busy) return;
    state = const DeleteState(busy: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(deleteGlobalAnnouncementProvider)(
        announcementId,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok():
          state = const DeleteState();
          _reloadLists();
        case Err(:final failure):
          state = DeleteState(errorMessage: failure.userMessage);
          if (failure is NotFoundFailure) _reloadLists();
      }
    } finally {
      link.close();
    }
  }

  void _reloadLists() {
    final full = globalAnnouncementsViewModelProvider;
    if (ref.exists(full)) unawaited(ref.read(full.notifier).reload());
    ref.invalidate(latestAnnouncementsViewModelProvider);
  }
}
