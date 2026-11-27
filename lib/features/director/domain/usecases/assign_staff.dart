import '../../../../core/error/result.dart';
import '../entities/staff.dart';
import '../repositories/director_repository.dart';

class AssignStaff {
  const AssignStaff(this._repo);

  final DirectorRepository _repo;

  Future<Result<void>> call(String offeringId, StaffAssignmentInput input) =>
      _repo.assignStaff(offeringId, input);
}
