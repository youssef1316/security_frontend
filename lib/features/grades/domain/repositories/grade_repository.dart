import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/bulk_publish_result.dart';
import '../entities/grade_edit.dart';
import '../entities/grade_input.dart';
import '../entities/student_grade.dart';
import '../entities/submission_grade.dart';

abstract interface class GradeRepository {
  /// `GET /api/student/grades`: published grades only.
  Future<Result<Paged<StudentGrade>>> listMine({int? page, int? pageSize});

  /// `PUT /api/offerings/{offeringId}/submissions/{submissionId}/grade` with
  /// `{mark, feedback}`: creates or updates the DRAFT. A published grade
  /// answers `409 grade.published_locked`.
  Future<Result<SubmissionGrade>> saveDraft(
    String offeringId,
    String submissionId,
    GradeInput input,
  );

  /// `POST .../submissions/{submissionId}/grade/publish` (Lecturer, no body).
  Future<Result<SubmissionGrade>> publish(
    String offeringId,
    String submissionId,
  );

  /// `POST .../assignments/{assignmentId}/grades/publish` (Lecturer, no body):
  /// every draft of the assignment, all or nothing.
  Future<Result<BulkPublishResult>> publishAll(
    String offeringId,
    String assignmentId,
  );

  /// `PATCH .../submissions/{submissionId}/grade` (Course Director) with only
  /// the changed fields, and `If-Match: <etag>`. Only a PUBLISHED grade can be
  /// edited. The answer carries the NEW etag. `409 grade.version_conflict`
  /// (stale), `428 grade.if_match_required`, `409 grade.not_published`.
  Future<Result<SubmissionGrade>> editPublished(
    String offeringId,
    String submissionId, {
    required String etag,
    required GradeEdit edit,
  });
}
