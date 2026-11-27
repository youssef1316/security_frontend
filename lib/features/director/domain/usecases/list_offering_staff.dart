import '../../../../core/error/result.dart';
import '../entities/staff.dart';
import '../repositories/director_repository.dart';

class ListOfferingStaff {
  const ListOfferingStaff(this._repo);

  final DirectorRepository _repo;

  Future<Result<List<StaffMember>>> call(String offeringId) =>
      _repo.listStaff(offeringId);
}
