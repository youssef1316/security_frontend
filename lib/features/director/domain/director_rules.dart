/// Limits of the Course Director forms (backend `Course` and `CourseOffering`
/// constants and validators).
const int courseCodeMaxLength = 20;
const int courseTitleMaxLength = 200;
const int courseDescriptionMaxLength = 4000;

/// The passing grade the form starts with (the server default).
const double defaultPassingGrade = 50;

/// The page size of the staff-directory search.
const int staffSearchPageSize = 10;

/// How long the search waits after the last key before it asks the server.
const Duration staffSearchDebounceDuration = Duration(milliseconds: 350);

/// The longest `q` the staff directory accepts.
const int staffSearchMaxLength = 100;
