import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/submission.dart';
import '../../submissions_providers.dart';

part 'assignment_attempts_view_model.g.dart';

/// "My attempts for this assignment": the student's submissions filtered by
/// assignment (bounded paging), newest attempt first.
@riverpod
class AssignmentAttemptsViewModel extends _$AssignmentAttemptsViewModel {
  @override
  Future<List<Submission>> build(String assignmentId) async {
    final result = await ref.read(listAssignmentAttemptsProvider)(assignmentId);
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }
}
