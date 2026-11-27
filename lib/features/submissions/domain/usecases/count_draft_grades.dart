import '../../../../core/error/result.dart';
import '../../../courses/domain/bounded_paging.dart';
import '../../../grades/domain/entities/submission_grade.dart';
import '../entities/draft_count.dart';
import '../repositories/submission_repository.dart';

/// Counts the draft grades of an assignment for the "Publish all drafts"
/// dialog. There is no count route, so the submission pages are read: at most
/// [boundedMaxPages] pages of [boundedPageSize]. When the list is longer than
/// that, the count is only a lower bound and `atLeast` is true.
class CountDraftGrades {
  const CountDraftGrades(this._repo);

  final SubmissionRepository _repo;

  Future<Result<DraftCount>> call(
    String offeringId,
    String assignmentId,
  ) async {
    var drafts = 0;
    for (var page = 1; page <= boundedMaxPages; page++) {
      final result = await _repo.listForAssignment(
        offeringId,
        assignmentId,
        page: page,
        pageSize: boundedPageSize,
      );
      switch (result) {
        case Err(:final failure):
          return Err<DraftCount>(failure);
        case Ok(:final value):
          drafts += value.items
              .where((s) => s.grade?.status == GradeStatus.draft)
              .length;
          if (page >= value.totalPages) {
            return Ok<DraftCount>(DraftCount(count: drafts));
          }
      }
    }
    return Ok<DraftCount>(DraftCount(count: drafts, atLeast: true));
  }
}
