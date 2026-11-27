/// A student's own submission (also the receipt of a new one). It has no
/// grade, mark or status: a grade only comes from the published grades list.
final class Submission {
  const Submission({
    required this.id,
    required this.offeringId,
    required this.assignmentId,
    required this.assignmentTitle,
    required this.attemptNo,
    required this.originalFilename,
    required this.contentType,
    required this.sizeBytes,
    required this.sha256,
    required this.submittedAt,
    required this.isLate,
  });

  final String id;
  final String offeringId;
  final String assignmentId;
  final String assignmentTitle;
  final int attemptNo;

  /// Shown with `Text` only, never used as a path.
  final String originalFilename;
  final String contentType;
  final int sizeBytes;
  final String sha256;
  final DateTime submittedAt;

  /// Decided by the server clock.
  final bool isLate;
}
