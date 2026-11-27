import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../director_providers.dart';
import '../../domain/director_rules.dart';
import '../../domain/entities/staff.dart';

part 'staff_search_view_model.freezed.dart';
part 'staff_search_view_model.g.dart';

/// How long the search waits after the last key. A provider so that a test
/// can shorten it.
@riverpod
Duration staffSearchDebounce(Ref ref) => staffSearchDebounceDuration;

@freezed
abstract class StaffSearchState with _$StaffSearchState {
  const factory StaffSearchState({
    @Default(StaffRole.ta) StaffRole role,
    @Default('') String query,

    /// The last page of results (kept while the next one loads).
    Paged<StaffDirectoryEntry>? results,
    @Default(false) bool loading,

    /// A fixed message when the search failed.
    String? errorMessage,
  }) = _StaffSearchState;
}

/// The debounced search of `GET /api/staff-directory?role=&q=` for the assign
/// dialog. Only the newest request may change the state. The query is trimmed
/// and cut to the length the server accepts.
@riverpod
class StaffSearchViewModel extends _$StaffSearchViewModel {
  Timer? _timer;
  int _request = 0;

  @override
  StaffSearchState build() {
    ref.onDispose(() => _timer?.cancel());
    // The first page (everyone with the role) loads when the dialog opens.
    Future<void>.microtask(() => _run(1));
    return const StaffSearchState(loading: true);
  }

  /// Waits for a pause in typing, then searches from page 1.
  void setQuery(String text) {
    final query = _clean(text);
    if (query == state.query) return;
    _timer?.cancel();
    state = state.copyWith(query: query);
    _timer = Timer(ref.read(staffSearchDebounceProvider), () => _run(1));
  }

  /// Searches the other role at once.
  void setRole(StaffRole role) {
    if (role == state.role) return;
    _timer?.cancel();
    state = state.copyWith(role: role, results: null);
    unawaited(_run(1));
  }

  Future<void> goToPage(int page) {
    if (page < 1) return Future<void>.value();
    _timer?.cancel();
    return _run(page);
  }

  Future<void> _run(int page) async {
    if (!ref.mounted) return;
    final request = ++_request;
    final role = state.role;
    final query = state.query;
    state = state.copyWith(loading: true, errorMessage: null);
    final result = await ref.read(searchStaffDirectoryProvider)(
      role: role,
      query: query.isEmpty ? null : query,
      page: page,
      pageSize: staffSearchPageSize,
    );
    if (!ref.mounted || request != _request) return;
    switch (result) {
      case Ok(:final value):
        state = state.copyWith(results: value, loading: false);
      case Err(:final failure):
        state = state.copyWith(
          loading: false,
          results: null,
          errorMessage: failure.userMessage,
        );
    }
  }

  static String _clean(String text) {
    final trimmed = text.trim();
    return trimmed.length > staffSearchMaxLength
        ? trimmed.substring(0, staffSearchMaxLength)
        : trimmed;
  }
}
