/// Limits of the Students Admin screens (backend `StudentLookupQuery` and
/// paging validators).
const int adminOfferingsPageSize = 20;
const int enrolmentsPageSize = 20;

/// The page size of the student lookup.
const int studentSearchPageSize = 10;

/// How long the lookup waits after the last key before it asks the server.
const Duration studentSearchDebounceDuration = Duration(milliseconds: 350);

/// The longest `q` the student lookup accepts.
const int studentSearchMaxLength = 100;

/// Why a search text cannot be sent, or null when it can. The server rejects
/// more than [studentSearchMaxLength] characters and any control character
/// (.NET `char.IsControl`: U+0000 to U+001F and U+007F to U+009F). The check
/// is early feedback only: the server checks again.
enum StudentQueryProblem { tooLong, controlCharacter }

StudentQueryProblem? checkStudentQuery(String text) {
  if (text.runes.any(_isControl)) return StudentQueryProblem.controlCharacter;
  if (text.length > studentSearchMaxLength) return StudentQueryProblem.tooLong;
  return null;
}

bool _isControl(int rune) => rune <= 0x1F || (rune >= 0x7F && rune <= 0x9F);
