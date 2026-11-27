/// Fixed texts of the assignments feature.
abstract final class AssignmentsStrings {
  static const String noAssignments = 'There are no assignments yet.';
  static const String overdue = 'Overdue';
  static const String open = 'Open';
  static const String noInstructions = 'No instructions.';
  static const String backToAssignments = 'Back to assignments';
  static const String instructions = 'Instructions';
  static const String due = 'Due';
  static const String maxMark = 'Maximum mark';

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
  static const String save = 'Save';
  static const String saving = 'Saving…';
  static const String cancel = 'Cancel';
  static const String created = 'Assignment created.';
  static const String updated = 'Assignment saved.';
}

/// A mark without needless zeros: `100`, `87.5`, `0.25`. Marks have at most
/// two decimals.
String formatMark(double value) {
  final text = value.toStringAsFixed(2);
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}
