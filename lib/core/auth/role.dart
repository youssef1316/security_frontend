/// The roles the client knows. The names must match the back end exactly
/// (guidelines section 4.2).
enum Role {
  student('Student'),
  ta('TA'),
  lecturer('Lecturer'),
  courseDirector('CourseDirector'),
  studentsAdmin('StudentsAdmin'),
  systemAdmin('SystemAdmin');

  const Role(this.apiName);

  final String apiName;

  /// Unknown roles are ignored, never guessed (FD7).
  static Role? fromApi(String s) =>
      Role.values.where((r) => r.apiName == s).firstOrNull;
}

/// Text for the UI.
extension RoleLabel on Role {
  String get label => switch (this) {
    Role.student => 'Student',
    Role.ta => 'Teaching assistant',
    Role.lecturer => 'Lecturer',
    Role.courseDirector => 'Course Director',
    Role.studentsAdmin => 'Students Admin',
    Role.systemAdmin => 'System Admin',
  };
}
