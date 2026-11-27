import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../courses/domain/bounded_paging.dart';
import '../entities/director_assignment.dart';
import '../repositories/director_repository.dart';

/// Finds one assignment in the D98 list (there is no "get one assignment"
/// route for a Course Director). The search is bounded. A missing assignment
/// is a [NotFoundFailure].
class FindDirectorAssignment {
  const FindDirectorAssignment(this._repo);

  final DirectorRepository _repo;

  Future<Result<DirectorAssignment>> call(
    String offeringId,
    String assignmentId,
  ) async {
    final wanted = assignmentId.toLowerCase();
    final result = await scanPages<DirectorAssignment>(
      (page, size) =>
          _repo.listAssignments(offeringId, page: page, pageSize: size),
      where: (a) => a.id.toLowerCase() == wanted,
      firstOnly: true,
    );
    return switch (result) {
      Ok(:final value) =>
        value.isEmpty
            ? const Err<DirectorAssignment>(NotFoundFailure())
            : Ok<DirectorAssignment>(value.first),
      Err(:final failure) => Err<DirectorAssignment>(failure),
    };
  }
}
