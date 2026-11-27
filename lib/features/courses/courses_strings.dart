/// Fixed texts of the courses feature. None of them comes from the server.
abstract final class CoursesStrings {
  static const String myCoursesTitle = 'My courses';
  static const String noCourses = 'You are not enrolled in any course yet.';
  static const String readOnly = 'Read-only';
  static const String active = 'Active';
  static const String open = 'Open';

  static const String materialsTab = 'Materials';
  static const String assignmentsTab = 'Assignments';
  static const String announcementsTab = 'Announcements';
  static const String staffTab = 'Staff';

  // Course Director in the offering shell
  static const String directorNoContent =
      'Course Directors do not have access to course materials, '
      'announcements or the assignment list. Use Assignments (for grading) '
      'and Staff.';
  static const String directorOnlyPage =
      'This page is only for the Course Director of this offering.';
  static const String backToDirected = 'Back to directed offerings';

  static const String noMaterials = 'There are no materials yet.';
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
  static const String clearDate = 'Clear date';
}
