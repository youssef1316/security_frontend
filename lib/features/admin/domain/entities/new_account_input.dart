import 'package:flutter/foundation.dart';

/// The global role an account can be created with. The course-scoped TA and
/// Lecturer rights come only from a Course Director. A CourseDirector needs a
/// department, and creating one hands over the department's active offerings.
enum AccountMarker {
  student('Student', 'Student'),
  ta('TA', 'Teaching assistant'),
  lecturer('Lecturer', 'Lecturer'),
  courseDirector('CourseDirector', 'Course Director');

  const AccountMarker(this.apiName, this.label);

  /// The spelling the API expects.
  final String apiName;
  final String label;
}

/// What the System Admin enters to create an account. Optional values are
/// null when left empty.
@immutable
class NewAccountInput {
  const NewAccountInput({
    required this.email,
    required this.fullName,
    this.marker,
    this.universityId,
    this.departmentId,
  });

  final String email;
  final String fullName;
  final AccountMarker? marker;
  final String? universityId;
  final String? departmentId;
}
