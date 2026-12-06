/// The fields a TA or Lecturer sets on an assignment (create and edit). It
/// holds nothing else: the offering comes from the path, the id and the dates
/// of creation come from the server.
final class AssignmentInput {
  const AssignmentInput({
    required this.title,
    required this.dueAt,
    required this.maxMark,
    this.instructions,
    this.isGraded = false,
    this.weightPercent,
    this.weekNumber,
  });

  final String title;

  /// Null clears the instructions (an edit replaces all the fields).
  final String? instructions;
  final DateTime dueAt;
  final double maxMark;

  /// When false, [weightPercent] must be null.
  final bool isGraded;

  /// Above 0 and at most 100 when graded, null when ungraded.
  final double? weightPercent;

  /// 1 to 12, or null for "General".
  final int? weekNumber;
}
