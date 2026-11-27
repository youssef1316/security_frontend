import '../../../../core/error/result.dart';
import '../entities/assignment.dart';
import '../entities/assignment_input.dart';
import '../repositories/assignment_repository.dart';

class UpdateAssignment {
  const UpdateAssignment(this._repo);

  final AssignmentRepository _repo;

  Future<Result<Assignment>> call(
    String offeringId,
    String assignmentId,
    AssignmentInput input,
  ) => _repo.update(offeringId, assignmentId, input);
}
