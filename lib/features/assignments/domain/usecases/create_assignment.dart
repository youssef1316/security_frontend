import '../../../../core/error/result.dart';
import '../entities/assignment.dart';
import '../entities/assignment_input.dart';
import '../repositories/assignment_repository.dart';

class CreateAssignment {
  const CreateAssignment(this._repo);

  final AssignmentRepository _repo;

  Future<Result<Assignment>> call(String offeringId, AssignmentInput input) =>
      _repo.create(offeringId, input);
}
