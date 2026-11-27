/// What the Course Director types in "Create course". The creator is the
/// signed-in user, so there is no `createdBy`.
final class CourseInput {
  const CourseInput({
    required this.code,
    required this.title,
    required this.credits,
    required this.departmentId,
    this.description,
    this.programmeId,
  });

  /// Upper case, trimmed.
  final String code;
  final String title;
  final int credits;

  /// Null when empty.
  final String? description;
  final String departmentId;
  final String? programmeId;
}

/// The course the server created. Only its id is needed (to add the first
/// offering, B2).
final class CreatedCourse {
  const CreatedCourse({required this.id, required this.code});

  final String id;
  final String code;
}
