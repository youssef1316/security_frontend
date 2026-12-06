/// What the Course Director types in "Create course". The creator is the
/// signed-in user, so there is no `createdBy`, and the department is the
/// director's own, so there is no `departmentId`.
final class CourseInput {
  const CourseInput({
    required this.code,
    required this.title,
    required this.credits,
    this.description,
    this.programmeId,
  });

  /// Upper case, trimmed.
  final String code;
  final String title;
  final int credits;

  /// Null when empty.
  final String? description;

  /// A programme of the director's own department, or null. The department
  /// itself is never sent: the server takes it from the director's profile.
  final String? programmeId;
}

/// The course the server created. Only its id is needed (to add the first
/// offering, B2).
final class CreatedCourse {
  const CreatedCourse({required this.id, required this.code});

  final String id;
  final String code;
}
