/// The title limit of an assignment (backend `Assignment.TitleMaxLength`).
const int assignmentTitleMaxLength = 200;

/// The instructions limit (backend `Assignment.InstructionsMaxLength`).
const int assignmentInstructionsMaxLength = 8000;

/// The earliest and latest due date the server accepts (UTC), a sanity window
/// from the backend (`AssignmentRules`): from 1 Jan 2000 to 1 Jan 2100.
final DateTime earliestDueAt = DateTime.utc(2000);
final DateTime latestDueAt = DateTime.utc(2100);

/// Client-side check of a due date, for early feedback only. Returns an error
/// message, or null when [value] is fine. A local date-time is compared as the
/// instant it is.
String? dueAtError(DateTime? value) {
  if (value == null) return 'Choose a due date and time';
  final instant = value.toUtc();
  if (instant.isBefore(earliestDueAt) || instant.isAfter(latestDueAt)) {
    return 'The due date must be between the years 2000 and 2100';
  }
  return null;
}
