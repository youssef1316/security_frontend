import '../../../../core/error/result.dart';
import '../entities/staff.dart';
import '../repositories/director_repository.dart';

class EndStaffAssignment {
  const EndStaffAssignment(this._repo);

  final DirectorRepository _repo;

  Future<Result<void>> call(String offeringId, String userId, StaffRole role) =>
      _repo.endStaffAssignment(offeringId, userId, role);
}
