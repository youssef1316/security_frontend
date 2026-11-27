/// A PUBLISHED grade as its student sees it. There is no draft, status or
/// grader. Feedback is server text: only ever shown with `Text`.
final class StudentGrade {
  const StudentGrade({
    required this.submissionId,
    required this.offeringId,
    required this.assignmentId,
    required this.assignmentTitle,
    required this.attemptNo,
    required this.mark,
    required this.maxMark,
    required this.releasedAt,
    this.feedback,
  });

  final String submissionId;
  final String offeringId;
  final String assignmentId;
  final String assignmentTitle;
  final int attemptNo;
  final double mark;
  final double maxMark;
  final String? feedback;
  final DateTime releasedAt;
}
