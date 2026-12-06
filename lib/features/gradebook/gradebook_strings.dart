/// Fixed texts of the gradebook feature. None of them comes from the server.
abstract final class GradebookStrings {
  static const String passingGrade = 'Passing grade';
  static const String noStudents = 'No students are enrolled in this offering.';
  static const String noAssignments =
      'This offering has no assignments yet, so there are no marks to show.';
  static const String tableLabel = 'Gradebook';

  // Columns
  static const String studentColumn = 'Student';
  static const String overallColumn = 'Overall';
  static const String resultColumn = 'Result';

  // Assignment header
  static const String ungraded = 'Ungraded';

  // Cells
  static const String draft = 'Draft';
  static const String awaitingGrade = 'Awaiting grade';
  static const String missing = 'Missing';
  static const String missingCountsAsZero = 'Counts as 0';
  static const String notDue = 'Not due';
  static const String unavailable = '—';

  // Overall
  static const String provisional = 'Provisional';
  static const String noGradesYet = 'No grades yet';
  static const String pass = 'Pass';
  static const String fail = 'Fail';

  static String passingGradeValue(String grade) => '$passingGrade: $grade%';

  /// "30% weight" in the header of a graded assignment.
  static String weight(String percent) => '$percent% weight';

  /// "Max 100" in the header of an assignment.
  static String maxMark(String max) => 'Max $max';

  /// "72.5 / 100".
  static String mark(String mark, String max) => '$mark / $max';

  /// "68.4%".
  static String percent(String value) => '$value%';
}
