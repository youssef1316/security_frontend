import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/director_assignment.dart';
import '../repositories/director_repository.dart';

/// The D98 list: the assignments of a directed offering, for grading.
class ListDirectorAssignments {
  const ListDirectorAssignments(this._repo);

  final DirectorRepository _repo;

  Future<Result<Paged<DirectorAssignment>>> call(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => _repo.listAssignments(offeringId, page: page, pageSize: pageSize);
}
