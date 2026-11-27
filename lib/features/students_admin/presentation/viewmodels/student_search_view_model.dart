import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../domain/entities/student_lookup_entry.dart';
import '../../domain/students_admin_rules.dart';
import '../../students_admin_providers.dart';
import '../../students_admin_strings.dart';

part 'student_search_view_model.freezed.dart';
part 'student_search_view_model.g.dart';

/// How long the search waits after the last key. A provider so that a test
/// can shorten it.
@riverpod
Duration studentSearchDebounce(Ref ref) => studentSearchDebounceDuration;

@freezed
abstract class StudentSearchState with _$StudentSearchState {
  const factory StudentSearchState({
    @Default('') String query,

    /// The last page of results (kept while the next one loads).
    Paged<StudentLookupEntry>? results,
    @Default(false) bool loading,

    /// A fixed message when the search text cannot be sent (too long, control
    /// character). No request is made then.
    String? queryError,

    /// A fixed message when the search failed.
    String? errorMessage,
  }) = _StudentSearchState;
}

/// The debounced search of `GET /api/students-admin/students?q=` for the enrol
/// dialog. Only the newest request may change the state. The text is trimmed;
/// a text of more than 100 characters, or with a control character, is
/// refused here and never sent.
@riverpod
class StudentSearchViewModel extends _$StudentSearchViewModel {
  Timer? _timer;
  int _request = 0;

  @override
  StudentSearchState build() {
    ref.onDispose(() => _timer?.cancel());
    // The first page (every student) loads when the dialog opens.
    Future<void>.microtask(() => _run(1));
    return const StudentSearchState(loading: true);
  }

  /// Waits for a pause in typing, then searches from page 1.
  void setQuery(String text) {
    final query = text.trim();
    if (query == state.query) return;
    _timer?.cancel();
    final problem = checkStudentQuery(query);
    if (problem != null) {
      // Answers still on the way belong to an older text: drop them.
      _request++;
      state = state.copyWith(
        query: query,
        loading: false,
        queryError: switch (problem) {
          StudentQueryProblem.tooLong => StudentsAdminStrings.searchTooLong,
          StudentQueryProblem.controlCharacter =>
            StudentsAdminStrings.searchControlChars,
        },
      );
      return;
    }
    state = state.copyWith(query: query, queryError: null);
    _timer = Timer(ref.read(studentSearchDebounceProvider), () => _run(1));
  }

  Future<void> goToPage(int page) {
    if (page < 1 || state.queryError != null) return Future<void>.value();
    _timer?.cancel();
    return _run(page);
  }

  Future<void> _run(int page) async {
    if (!ref.mounted || state.queryError != null) return;
    final request = ++_request;
    final query = state.query;
    state = state.copyWith(loading: true, errorMessage: null);
    final result = await ref.read(searchStudentsProvider)(
      query: query.isEmpty ? null : query,
      page: page,
      pageSize: studentSearchPageSize,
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
}
