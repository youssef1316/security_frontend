import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../admin_strings.dart';
import '../../domain/admin_rules.dart';

part 'users_search_view_model.freezed.dart';
part 'users_search_view_model.g.dart';

/// How long the search waits after the last key. A provider so that a test
/// can shorten it.
@riverpod
Duration userSearchDebounce(Ref ref) => userSearchDebounceDuration;

@freezed
abstract class UsersSearchState with _$UsersSearchState {
  const factory UsersSearchState({
    /// The text the list is loaded with (trimmed, empty means "everyone").
    @Default('') String query,

    /// A fixed message when the typed text cannot be sent. Nothing is
    /// requested then and the list keeps the last good query.
    String? error,
  }) = _UsersSearchState;
}

/// The debounced search box of the user list. The list watches [query]: a new
/// query starts again at page 1. A text of more than 100 characters, or with a
/// control character, is refused here and never sent.
@riverpod
class UsersSearchViewModel extends _$UsersSearchViewModel {
  Timer? _timer;

  @override
  UsersSearchState build() {
    ref.onDispose(() => _timer?.cancel());
    return const UsersSearchState();
  }

  void setText(String text) {
    _timer?.cancel();
    final query = text.trim();
    final problem = checkUserQuery(query);
    if (problem != null) {
      state = state.copyWith(
        error: switch (problem) {
          TextProblem.tooLong => AdminStrings.searchTooLong,
          _ => AdminStrings.searchControlChars,
        },
      );
      return;
    }
    if (state.error != null) state = state.copyWith(error: null);
    if (query == state.query) return;
    _timer = Timer(ref.read(userSearchDebounceProvider), () {
      if (!ref.mounted) return;
      state = state.copyWith(query: query);
    });
  }
}
