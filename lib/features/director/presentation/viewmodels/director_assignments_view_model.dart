import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../director_providers.dart';
import '../../domain/entities/director_assignment.dart';

part 'director_assignments_view_model.g.dart';

/// The page size of the D98 assignment list.
const int directorAssignmentsPageSize = 20;

/// The assignments of one directed offering (D98), one page at a time.
@riverpod
class DirectorAssignmentsViewModel extends _$DirectorAssignmentsViewModel {
  int _request = 0;

  @override
  Future<Paged<DirectorAssignment>> build(String offeringId) => _load(1);

  Future<Paged<DirectorAssignment>> _load(int page) async {
    final result = await ref.read(listDirectorAssignmentsProvider)(
      offeringId,
      page: page,
      pageSize: directorAssignmentsPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Paged<DirectorAssignment>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
