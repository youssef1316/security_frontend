// Limits and checks of the security reports (backend `ReportFilters`,
// `SecurityReportRules`). They give early feedback only: the server checks
// every value again.

/// The page size of every report table.
const int reportPageSize = 20;

/// The page size of the access report (one section per user is long).
const int accessReportPageSize = 10;

/// `page * pageSize` may not be more than this (the server answers `400`).
const int reportMaxDepth = 10000;

/// How many privileged actions an access report section lists (the total is
/// exact).
const int accessSectionMaxItems = 25;

/// Longest `action` and `entityType` filter (backend `ActionMaxLength`).
const int reportTokenMaxLength = 64;

/// Longest `email` filter (backend `EmailMaxLength`).
const int reportEmailMaxLength = 256;

/// True when asking for [page] would pass the depth the server allows.
bool exceedsReportDepth(int page, int pageSize) =>
    page * pageSize > reportMaxDepth;

final RegExp _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// True for a UUID in the usual `8-4-4-4-12` form.
bool isUuid(String text) => _uuidPattern.hasMatch(text);

/// True for a plain IPv4 or IPv6 address: no port, no zone, no mask (same
/// rule as the server).
bool isIpAddress(String text) {
  if (text.isEmpty || text.length > 45) return false;
  if (!text.contains('.') && !text.contains(':')) return false;
  if (text.contains('%') || text.contains('/')) return false;
  try {
    if (text.contains(':')) {
      Uri.parseIPv6Address(text);
    } else {
      Uri.parseIPv4Address(text);
    }
    return true;
  } on FormatException {
    return false;
  }
}

final RegExp _tokenPattern = RegExp(r'^[A-Za-z0-9._-]*$');

/// Why a text filter cannot be sent.
enum FilterTextProblem { tooLong, badCharacters }

/// An action or entity type name: letters, digits and `. _ -`, at most 64.
FilterTextProblem? checkToken(String text) {
  if (text.length > reportTokenMaxLength) return FilterTextProblem.tooLong;
  if (!_tokenPattern.hasMatch(text)) return FilterTextProblem.badCharacters;
  return null;
}

/// The email part: at most 256 characters and no control character.
FilterTextProblem? checkEmailPart(String text) {
  if (text.length > reportEmailMaxLength) return FilterTextProblem.tooLong;
  if (text.runes.any((r) => r < 0x20 || r == 0x7f)) {
    return FilterTextProblem.badCharacters;
  }
  return null;
}
