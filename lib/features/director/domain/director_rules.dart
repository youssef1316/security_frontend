/// Limits of the Course Director forms (backend `Course` and `CourseOffering`
/// constants and validators).
const int courseCodeMaxLength = 20;
const int courseTitleMaxLength = 200;
const int courseDescriptionMaxLength = 4000;
const int termMaxLength = 10;

/// The terms the offering form offers. The backend accepts any short text of
/// letters, digits, spaces, `.`, `_` and `-` (at most [termMaxLength]
/// characters; its demo data uses `Term 1`), so this is a fixed pick list of
/// values that pass that rule.
const List<String> offeringTerms = ['Term 1', 'Term 2', 'Term 3', 'Summer'];

/// The page size of the staff-directory search.
const int staffSearchPageSize = 10;

/// How long the search waits after the last key before it asks the server.
const Duration staffSearchDebounceDuration = Duration(milliseconds: 350);

/// The longest `q` the staff directory accepts.
const int staffSearchMaxLength = 100;
