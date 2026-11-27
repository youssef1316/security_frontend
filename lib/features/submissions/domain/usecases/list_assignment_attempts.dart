import '../../../../core/error/result.dart';
import '../../../courses/domain/bounded_paging.dart';
import '../entities/submission.dart';
import '../repositories/submission_repository.dart';

/// The student's attempts for one assignment. There is no route that filters
/// by assignment, so the list of the student's submissions is read (a bounded
/// number of pages) and filtered here. Newest attempt first.
class ListAssignmentAttempts {
  const ListAssignmentAttempts(this._repo);

  final SubmissionRepository _repo;

  Future<Result<List<Submission>>> call(String assignmentId) async {
    final wanted = assignmentId.toLowerCase();
    final result = await scanPages<Submission>(
      (page, size) => _repo.listMine(page: page, pageSize: size),
      where: (s) => s.assignmentId.toLowerCase() == wanted,
    );
    return switch (result) {
      Ok(:final value) => Ok<List<Submission>>(
        List<Submission>.of(value)
          ..sort((a, b) => b.attemptNo.compareTo(a.attemptNo)),
      ),
      Err(:final failure) => Err<List<Submission>>(failure),
    };
  }
}
