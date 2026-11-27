import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../director_providers.dart';
import '../../domain/entities/director_assignment.dart';

part 'director_assignment_detail_view_model.g.dart';

/// One assignment, found again in the D98 list (bounded search). The
/// submissions page of a Course Director takes its title, due date and maximum
/// mark from here.
@riverpod
class DirectorAssignmentDetailViewModel
    extends _$DirectorAssignmentDetailViewModel {
  @override
  Future<DirectorAssignment> build(
    String offeringId,
    String assignmentId,
  ) async {
    final result = await ref.read(findDirectorAssignmentProvider)(
      offeringId,
      assignmentId,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }
}
