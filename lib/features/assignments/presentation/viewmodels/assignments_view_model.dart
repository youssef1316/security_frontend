import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../courses/domain/bounded_paging.dart';
import '../../assignments_providers.dart';
import '../../domain/entities/assignment.dart';

part 'assignments_view_model.g.dart';

/// All the assignments of one offering, by due date. The list is grouped by
/// week and the form needs every graded weight, so every page is read (a
/// bounded scan of at most [boundedMaxPages] pages of [boundedPageSize]).
@riverpod
class AssignmentsViewModel extends _$AssignmentsViewModel {
  @override
  Future<List<Assignment>> build(String offeringId) async {
    final result = await scanPages<Assignment>(
      (page, size) => ref.read(listAssignmentsProvider)(
        offeringId,
        page: page,
        pageSize: size,
      ),
    );
    return switch (result) {
      Ok(:final value) => List<Assignment>.unmodifiable(value),
      Err(:final failure) => throw failure,
    };
  }
}
