import '../../../../core/error/result.dart';
import '../../../courses/domain/bounded_paging.dart';
import '../../../grades/domain/entities/submission_grade.dart';
import '../entities/draft_count.dart';
import '../repositories/submission_repository.dart';

/// Counts the draft grades of an assignment, and the students whose latest
/// submission has no grade, for the "Publish all drafts" button and dialog.
/// There is no count route, so the submission pages are read: at most
/// [boundedMaxPages] pages of [boundedPageSize]. When the list is longer than
/// that, the numbers are only lower bounds and `atLeast` is true.
///
/// A student with several attempts counts once, by their latest attempt: an
/// older attempt without a grade does not block publishing.
class CountDraftGrades {
  const CountDraftGrades(this._repo);

  final SubmissionRepository _repo;

  Future<Result<DraftCount>> call(
    String offeringId,
    String assignmentId,
  ) async {
    var drafts = 0;
    // The latest attempt of each student: attempt number and whether it has a
    // grade.
    final latest = <String, ({int attempt, bool graded})>{};
    int ungraded() => latest.values.where((l) => !l.graded).length;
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
          for (final s in value.items) {
            final seen = latest[s.studentId];
            if (seen == null || s.attemptNo > seen.attempt) {
              latest[s.studentId] = (
                attempt: s.attemptNo,
                graded: s.grade != null,
              );
            }
          }
          if (page >= value.totalPages) {
            return Ok<DraftCount>(
              DraftCount(count: drafts, ungraded: ungraded()),
            );
          }
      }
    }
    return Ok<DraftCount>(
      DraftCount(count: drafts, ungraded: ungraded(), atLeast: true),
    );
  }
}
