/// Fixed texts of the assignments feature.
abstract final class AssignmentsStrings {
  static const String overdue = 'Overdue';
  static const String open = 'Open';
  static const String noInstructions = 'No instructions.';
  static const String backToAssignments = 'Back to week';
  static const String instructions = 'Instructions';
  static const String due = 'Due';
  static const String maxMark = 'Maximum mark';
  static const String graded = 'Graded';
  static const String ungraded = 'Ungraded';
  static const String gradingColumn = 'Grading';

  // Staff actions
  static const String newAssignment = 'New assignment';
  static const String editAssignment = 'Edit';
  static const String editAssignmentTitle = 'Edit assignment';
  static const String viewSubmissions = 'View submissions';
  static const String titleLabel = 'Title';
  static const String instructionsLabel = 'Instructions (optional)';
  static const String dueLabel = 'Due date and time';
  static const String maxMarkLabel = 'Maximum mark';
  static const String maxMarkHelp = 'Above 0 and at most 999.99';
  static const String gradedLabel = 'Graded';
  static const String gradedHelp =
      'A graded assignment counts towards the course total. An ungraded one '
      'never does.';
  static const String weightLabel = 'Weight (%)';
  static const String weightHelp = 'Above 0 and at most 100';
  static const String weekLabel = 'Week (optional)';
  static const String noWeek = 'General (no week)';
  static const String weightLocked =
      'Grades of this assignment are already published, so Graded and Weight '
      'can no longer be changed.';
  static const String save = 'Save';
  static const String saving = 'Saving…';
  static const String cancel = 'Cancel';
  static const String created = 'Assignment created.';
  static const String updated = 'Assignment saved.';
}

/// "Graded, 25%" or "Ungraded", for the badge of an assignment.
String gradingLabel(bool isGraded, double? weightPercent) {
  if (!isGraded) return AssignmentsStrings.ungraded;
  return weightPercent == null
      ? AssignmentsStrings.graded
      : '${AssignmentsStrings.graded} ${formatMark(weightPercent)}%';
}

/// "40% of 100% used" for the weight hint of the assignment form.
String weightUsedText(double used) => '${formatMark(used)}% of 100% used';

/// "60% left" for the weight hint of the assignment form.
String weightLeftText(double left) => '${formatMark(left)}% left';

/// A mark without needless zeros: `100`, `87.5`, `0.25`. Marks have at most
/// two decimals.
String formatMark(double value) {
  final text = value.toStringAsFixed(2);
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}
