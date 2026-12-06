/// Fixed texts of the Course Director feature. None of them comes from the
/// server.
abstract final class DirectorStrings {
  // Directed offerings
  static const String directedTitle = 'Directed offerings';
  static const String noDirected =
      'You do not direct any offering yet. Create a course, then add its '
      'first offering.';
  static const String createCourse = 'Create course';
  static const String staff = 'Staff';
  static const String assignments = 'Assignments';
  static const String newOffering = 'New offering';

  // Assignments for grading (D98)
  static const String assignmentsTitle = 'Assignments for grading';
  static const String noAssignments = 'There are no assignments yet.';
  static const String viewSubmissions = 'View submissions';

  // Create course
  static const String createCourseTitle = 'Create course';
  static const String codeLabel = 'Course code';
  static const String codeHelp = '2 to 20 uppercase letters or digits';
  static const String titleLabel = 'Title';
  static const String creditsLabel = 'Credits';
  static const String creditsHelp = 'Between 1 and 120';
  static const String descriptionLabel = 'Description (optional)';
  static const String departmentLabel = 'Department';
  static const String departmentHelp =
      'Your own department. New courses always belong to it.';
  static const String noDepartmentValue = 'None';
  static const String noDepartment =
      'You have no department, so you cannot create a course. Ask a System '
      'Admin to set your department.';
  static const String programmeLabel = 'Programme (optional)';
  static const String noProgramme = 'No programme';
  static const String create = 'Create';
  static const String creating = 'Creating…';
  static const String codeTaken = 'This course code is already used.';
  static const String courseCreated =
      'Course created. Now add its first offering.';

  // Create offering
  static const String createOfferingTitle = 'Create offering';
  static const String academicYearLabel = 'Academic year';
  static const String academicYearHelp = 'Format YYYY/YY, for example 2026/27';
  static const String termLabel = 'Semester';
  static const String termRequired = 'Choose a semester';
  static const String datesLabel = 'Dates (calculated)';
  static const String datesHelp =
      'Semester 1: 15 Sep to 15 Dec of the first year. Semester 2: 15 Jan to '
      '15 Apr of the second year. The server sets them.';
  static const String datesPending = 'Enter a valid year and choose a semester';
  static const String passingGradeLabel = 'Passing grade (%)';
  static const String passingGradeHelp =
      'A student completes the course with a total of at least this. '
      'Between 0 and 100, default 50.';
  static const String offeringExists =
      'An offering for this course, year and term already exists.';
  static const String courseNotFound =
      'This course was not found, or it is not yours.';
  static const String offeringCreated = 'Offering created.';
  static const String cancel = 'Cancel';

  // Passing grade (edit)
  static const String editPassingGrade = 'Passing grade';
  static const String passingGradeTitle = 'Edit passing grade';
  static const String passingGradeSaved = 'Passing grade saved.';
  static const String save = 'Save';
  static const String saving = 'Saving…';

  // Offering staff
  static const String staffTitle = 'Staff';
  static const String noStaff = 'No TA or Lecturer is assigned yet.';
  static const String assignStaff = 'Assign staff';
  static const String assignStaffTitle = 'Assign staff';
  static const String roleLabel = 'Role';
  static const String searchLabel = 'Search by name or university ID';
  static const String noPeople = 'No one found.';
  static const String choosePerson = 'Choose a person from the list.';
  static const String validUntilLabel = 'Valid until (optional)';
  static const String validUntilHelp =
      'Leave empty for no end date. Must be in the future.';
  static const String validUntilFuture = 'Choose a time in the future.';
  static const String assign = 'Assign';
  static const String assigning = 'Assigning…';
  static const String staffAssigned = 'Staff assigned.';
  static const String alreadyAssigned =
      'This person already has this role on the offering.';
  static const String cannotBeAssigned = 'This person cannot be assigned.';
  static const String endAssignment = 'End assignment';
  static const String endAssignmentTitle = 'End this assignment?';
  static const String assignmentEnded = 'Assignment ended.';
  static const String noEndDate = 'No end date';
  static const String selected = 'Selected';

  static String endAssignmentMessage(String name, String role) =>
      '$name will no longer be $role on this offering. '
      'This takes effect at once.';
}
