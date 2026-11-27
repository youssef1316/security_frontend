import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/assignment.dart';
import '../repositories/assignment_repository.dart';

class ListAssignments {
  const ListAssignments(this._repo);

  final AssignmentRepository _repo;

  Future<Result<Paged<Assignment>>> call(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => _repo.list(offeringId, page: page, pageSize: pageSize);
}
