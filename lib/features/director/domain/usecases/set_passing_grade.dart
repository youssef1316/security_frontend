import '../../../../core/error/result.dart';
import '../repositories/director_repository.dart';

class SetPassingGrade {
  const SetPassingGrade(this._repo);

  final DirectorRepository _repo;

  Future<Result<void>> call(String offeringId, double passingGrade) =>
      _repo.setPassingGrade(offeringId, passingGrade);
}
