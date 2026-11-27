import '../../../../core/error/result.dart';
import '../entities/offering_input.dart';
import '../repositories/director_repository.dart';

class CreateOffering {
  const CreateOffering(this._repo);

  final DirectorRepository _repo;

  Future<Result<void>> call(String courseId, OfferingInput input) =>
      _repo.createOffering(courseId, input);
}
