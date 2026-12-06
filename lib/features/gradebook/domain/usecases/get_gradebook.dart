import '../../../../core/error/result.dart';
import '../entities/gradebook.dart';
import '../repositories/gradebook_repository.dart';

class GetGradebook {
  const GetGradebook(this._repo);

  final GradebookRepository _repo;

  Future<Result<Gradebook>> call(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => _repo.get(offeringId, page: page, pageSize: pageSize);
}
