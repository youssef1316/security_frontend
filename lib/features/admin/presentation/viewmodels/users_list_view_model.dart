import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../admin_providers.dart';
import '../../domain/accounts_scope.dart';
import '../../domain/admin_rules.dart';
import '../../domain/entities/admin_user.dart';
import 'users_search_view_model.dart';

part 'users_list_view_model.g.dart';

/// The users, one page at a time, filtered by the search query. A new query
/// starts again at page 1.
@riverpod
class UsersListViewModel extends _$UsersListViewModel {
  int _request = 0;
  int _page = 1;

  @override
  Future<Paged<AdminUser>> build({AccountsScope scope = AccountsScope.admin}) {
    _page = 1;
    final query = ref.watch(
      usersSearchViewModelProvider(scope: scope).select((s) => s.query),
    );
    return _load(query, 1);
  }

  Future<Paged<AdminUser>> _load(String query, int page) async {
    final result = await ref.read(listUsersProvider(scope: scope))(
      query: query.isEmpty ? null : query,
      page: page,
      pageSize: usersPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  String get _query =>
      ref.read(usersSearchViewModelProvider(scope: scope)).query;

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Paged<AdminUser>>();
    final next = await AsyncValue.guard(() => _load(_query, page));
    if (!ref.mounted || request != _request) return;
    if (next.hasValue) _page = page;
    state = next;
  }

  /// Loads the current page again (after a change). When the page is now past
  /// the end, the last page is shown. The old page stays visible meanwhile.
  Future<void> reload() async {
    final request = ++_request;
    final query = _query;
    final next = await AsyncValue.guard(() async {
      final page = await _load(query, _page);
      if (page.items.isEmpty && _page > 1 && page.totalPages > 0) {
        return _load(query, page.totalPages);
      }
      return page;
    });
    if (!ref.mounted || request != _request) return;
    if (next.hasValue) _page = next.requireValue.page;
    state = next;
  }
}
