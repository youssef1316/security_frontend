import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../announcements_providers.dart';
import '../../domain/entities/announcement.dart';
import 'global_announcements_view_model.dart' show announcementsPageSize;

part 'offering_announcements_view_model.g.dart';

/// The announcements of one offering, newest first, one page at a time.
@riverpod
class OfferingAnnouncementsViewModel extends _$OfferingAnnouncementsViewModel {
  int _request = 0;

  @override
  Future<Paged<Announcement>> build(String offeringId) => _load(1);

  Future<Paged<Announcement>> _load(int page) async {
    final result = await ref.read(listOfferingAnnouncementsProvider)(
      offeringId,
      page: page,
      pageSize: announcementsPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Paged<Announcement>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
