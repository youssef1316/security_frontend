/// The fields a TA or Lecturer sets on an assignment (create and edit). It
/// holds nothing else: the offering comes from the path, the id and the dates
/// of creation come from the server.
final class AssignmentInput {
  const AssignmentInput({
    required this.title,
    required this.dueAt,
    required this.maxMark,
    this.instructions,
  });

  final String title;

  /// Null clears the instructions (an edit replaces all the fields).
  final String? instructions;
  final DateTime dueAt;
  final double maxMark;
}
