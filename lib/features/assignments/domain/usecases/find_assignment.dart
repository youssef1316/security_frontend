import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../courses/domain/bounded_paging.dart';
import '../entities/assignment.dart';
import '../repositories/assignment_repository.dart';

/// Finds one assignment in the offering's list (there is no "get one
/// assignment" route for a student). The search is bounded. A missing
/// assignment is a [NotFoundFailure].
class FindAssignment {
  const FindAssignment(this._repo);

  final AssignmentRepository _repo;

  Future<Result<Assignment>> call(
    String offeringId,
    String assignmentId,
  ) async {
    final wanted = assignmentId.toLowerCase();
    final result = await scanPages<Assignment>(
      (page, size) => _repo.list(offeringId, page: page, pageSize: size),
      where: (a) => a.id.toLowerCase() == wanted,
      firstOnly: true,
    );
    return switch (result) {
      Ok(:final value) =>
        value.isEmpty
            ? const Err<Assignment>(NotFoundFailure())
            : Ok<Assignment>(value.first),
      Err(:final failure) => Err<Assignment>(failure),
    };
  }
}
