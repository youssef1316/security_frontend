import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../assignments_providers.dart';
import '../../domain/entities/assignment.dart';

part 'assignment_detail_view_model.g.dart';

/// One assignment, found again in the offering's list (bounded search).
@riverpod
class AssignmentDetailViewModel extends _$AssignmentDetailViewModel {
  @override
  Future<Assignment> build(String offeringId, String assignmentId) async {
    final result = await ref.read(findAssignmentProvider)(
      offeringId,
      assignmentId,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }
}
