import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/staff_submission.dart';
import '../repositories/submission_repository.dart';

class ListAssignmentSubmissions {
  const ListAssignmentSubmissions(this._repo);

  final SubmissionRepository _repo;

  Future<Result<Paged<StaffSubmission>>> call(
    String offeringId,
    String assignmentId, {
    int? page,
    int? pageSize,
  }) => _repo.listForAssignment(
    offeringId,
    assignmentId,
    page: page,
    pageSize: pageSize,
  );
}
