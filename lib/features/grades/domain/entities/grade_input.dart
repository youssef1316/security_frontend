/// The fields a TA or Lecturer sets on a draft grade. The submission is in
/// the path and the grader is the signed-in user, so neither is here.
final class GradeInput {
  const GradeInput({required this.mark, this.feedback});

  final double mark;

  /// Null when the feedback is empty.
  final String? feedback;
}
