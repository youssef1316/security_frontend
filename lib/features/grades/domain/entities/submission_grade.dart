/// The state of a grade as staff see it. A published grade never goes back to
/// a draft (APP_FLOW section 9).
enum GradeStatus { draft, published }

/// A grade as TA, Lecturer and Course Director see it in the submissions list
/// (drafts included). It has no `maxMark`: the maximum comes from the
/// assignment. Feedback is server text: only ever shown with `Text`.
final class SubmissionGrade {
  const SubmissionGrade({
    required this.id,
    required this.submissionId,
    required this.mark,
    required this.status,
    required this.updatedAt,
    required this.etag,
    this.feedback,
    this.releasedAt,
  });

  final String id;
  final String submissionId;
  final double mark;
  final String? feedback;
  final GradeStatus status;
  final DateTime updatedAt;
  final DateTime? releasedAt;

  /// The quoted row version. The Course Director sends it back as `If-Match`
  /// (F7). Never shown.
  final String etag;

  bool get isDraft => status == GradeStatus.draft;
  bool get isPublished => status == GradeStatus.published;
}
