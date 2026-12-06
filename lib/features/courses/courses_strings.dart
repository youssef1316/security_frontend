/// Fixed texts of the courses feature. None of them comes from the server.
abstract final class CoursesStrings {
  static const String myCoursesTitle = 'My courses';
  static const String noCourses = 'You are not enrolled in any course yet.';
  static const String readOnly = 'Read-only';
  static const String active = 'Active';
  static const String open = 'Open';

  static const String weeksTab = 'Weeks';
  static const String materialsTab = 'Materials';
  static const String assignmentsTab = 'Assignments';
  static const String announcementsTab = 'Announcements';
  static const String staffTab = 'Staff';
  static const String gradebookTab = 'Gradebook';

  // Course Director in the offering shell
  static const String directorNoContent =
      'Course Directors do not have access to course materials, '
      'announcements or the assignment list. Use Assignments (for grading) '
      'and Staff.';
  static const String directorOnlyPage =
      'This page is only for the Course Director of this offering.';
  static const String staffAndDirectorOnlyPage =
      'This page is only for the staff and the Course Director of this '
      'offering.';
  static const String backToDirected = 'Back to directed offerings';

  static const String download = 'Download';
  static const String downloadHint =
      'If the download does not start, reload the list.';
  static const String downloadFailed = 'The download could not be started.';
  static const String copyHash = 'Copy SHA-256';
  static const String hashCopied = 'SHA-256 copied.';

  static const String backToCourses = 'Back to my courses';
  static const String courseSections = 'Course sections';

  // Teaching offerings (TA and Lecturer)
  static const String teachingTitle = 'Teaching offerings';
  static const String noTeaching = 'You do not teach any course right now.';
  static const String roleColumn = 'Role';

  // Materials: staff actions
  static const String uploadMaterial = 'Upload material';
  static const String titleLabel = 'Title (optional)';
  static const String titleHelp =
      'If you leave this empty, the file name is used.';
  static const String visibleFromLabel = 'Visible from (optional)';
  static const String visibleFromHelp =
      'Students see the material from this date and time.';
  static const String upload = 'Upload';
  static const String uploading = 'Uploading…';
  static const String uploadProgress = 'Upload progress';
  static const String cancel = 'Cancel';
  static const String materialUploaded = 'Material uploaded.';
  static const String deleteMaterial = 'Delete';
  static const String deleteMaterialTitle = 'Delete this material?';
  static const String deleteMaterialMessage =
      'Students will no longer see this material.';
  static const String materialDeleted = 'Material deleted.';
  static const String hiddenUntil = 'Hidden until';
  static const String hideFromStudents = 'Hide from students';
  static const String hideFromStudentsHelp =
      'Students will not see this material until you show it.';
  static const String weekLabel = 'Week (optional)';
  static const String noWeek = 'General (no week)';
  static const String visibilityColumn = 'Visibility';
  static const String hiddenChip = 'Hidden';
  static const String visibleChip = 'Visible';
  static const String hideAction = 'Hide';
  static const String showAction = 'Show';
  static const String materialHidden = 'Material hidden from students.';
  static const String materialShown = 'Material shown to students.';

  // Offering header (all roles)
  static const String passingGradeLabel = 'Passing grade';
  static const String weeksLabel = 'Weeks';
  static const String enrolmentLabel = 'Enrolment';
  static const String completed = 'Completed';
  static const String weekColumn = 'Week';
  static const String datesColumn = 'Dates';

  static String passingGradeValue(String grade) => '$grade%';
  static const String clearDate = 'Clear date';

  // Weeks grid and week page
  static const String generalWeekTitle = 'General';
  static const String generalWeekHint = 'Content that belongs to no week';
  static const String thisWeek = 'This week';
  static const String weekEmpty = 'Nothing here yet';
  static const String backToWeeks = 'Back to weeks';
  static const String weekNotFound = 'This week does not exist.';
  static const String materialsHeading = 'Materials';
  static const String assignmentsHeading = 'Assignments';
  static const String noWeekMaterials = 'No materials in this week.';
  static const String noWeekAssignments = 'No assignments in this week.';

  static String materialCount(int n) => n == 1 ? '1 material' : '$n materials';
  static String assignmentCount(int n) =>
      n == 1 ? '1 assignment' : '$n assignments';
}
