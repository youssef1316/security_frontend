import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../domain/entities/submission.dart';
import '../../submissions_providers.dart';

part 'my_submissions_view_model.g.dart';

/// The page size of the submissions list.
const int submissionsPageSize = 20;

/// The student's own submissions, newest first, one page at a time.
@riverpod
class MySubmissionsViewModel extends _$MySubmissionsViewModel {
  int _request = 0;

  @override
  Future<Paged<Submission>> build() => _load(1);

  Future<Paged<Submission>> _load(int page) async {
    final result = await ref.read(listMySubmissionsProvider)(
      page: page,
      pageSize: submissionsPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Paged<Submission>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
