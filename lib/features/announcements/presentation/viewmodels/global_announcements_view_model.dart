import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../announcements_providers.dart';
import '../../domain/entities/announcement.dart';

part 'global_announcements_view_model.g.dart';

/// The page size of the full list.
const int announcementsPageSize = 20;

/// The global announcements, newest first, one page at a time.
@riverpod
class GlobalAnnouncementsViewModel extends _$GlobalAnnouncementsViewModel {
  int _page = 1;
  int _request = 0;

  @override
  Future<Paged<Announcement>> build() => _load(_page);

  Future<Paged<Announcement>> _load(int page) async {
    final result = await ref.read(listGlobalAnnouncementsProvider)(
      page: page,
      pageSize: announcementsPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  /// Loads another page. The old page stays visible while it loads.
  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    _page = page;
    state = const AsyncLoading<Paged<Announcement>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }

  /// Loads the current page again (after a create or a delete). When the page
  /// is now past the end, the last page is shown. The old page stays visible
  /// while it loads.
  Future<void> reload() async {
    final request = ++_request;
    final next = await AsyncValue.guard(() async {
      final page = await _load(_page);
      if (page.items.isEmpty && _page > 1 && page.totalPages > 0) {
        _page = page.totalPages;
        return _load(_page);
      }
      return page;
    });
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}

/// How many announcements the compact panel shows.
const int latestAnnouncementsCount = 3;

/// The newest [latestAnnouncementsCount] announcements, for landing pages.
@riverpod
class LatestAnnouncementsViewModel extends _$LatestAnnouncementsViewModel {
  @override
  Future<List<Announcement>> build() async {
    final result = await ref.watch(listGlobalAnnouncementsProvider)(
      page: 1,
      pageSize: latestAnnouncementsCount,
    );
    return switch (result) {
      Ok(:final value) => value.items,
      Err(:final failure) => throw failure,
    };
  }
}
