import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../assignments_providers.dart';
import '../../domain/entities/assignment.dart';

part 'assignments_view_model.g.dart';

/// The page size of the assignment list.
const int assignmentsPageSize = 20;

/// The assignments of one offering, by due date, one page at a time.
@riverpod
class AssignmentsViewModel extends _$AssignmentsViewModel {
  int _request = 0;

  @override
  Future<Paged<Assignment>> build(String offeringId) => _load(1);

  Future<Paged<Assignment>> _load(int page) async {
    final result = await ref.read(listAssignmentsProvider)(
      offeringId,
      page: page,
      pageSize: assignmentsPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Paged<Assignment>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
