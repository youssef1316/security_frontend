import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/gradebook.dart';
import '../../gradebook_providers.dart';

part 'gradebook_view_model.g.dart';

/// Students per page (the server allows 1 to 100).
const int gradebookPageSize = 25;

/// The gradebook of one offering, one page of students at a time. It only
/// holds what the server sent: no grade is worked out here.
@riverpod
class GradebookViewModel extends _$GradebookViewModel {
  int _request = 0;

  @override
  Future<Gradebook> build(String offeringId) => _load(1);

  Future<Gradebook> _load(int page) async {
    final result = await ref.read(getGradebookProvider)(
      offeringId,
      page: page,
      pageSize: gradebookPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Gradebook>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
