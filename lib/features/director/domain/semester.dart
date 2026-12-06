/// The two semesters an offering can have. The server calculates the dates
/// from the academic year and the semester (backend `Semester`), so the
/// client only shows them (read-only) and never sends them.
///
/// - Semester 1: 15 Sep to 15 Dec of the first year.
/// - Semester 2: 15 Jan to 15 Apr of the second year.
enum Semester {
  semester1('Semester 1'),
  semester2('Semester 2');

  const Semester(this.apiName);

  /// The text the API uses for `term`.
  final String apiName;

  /// Null for any other name (never guessed).
  static Semester? fromApi(String name) =>
      Semester.values.where((s) => s.apiName == name).firstOrNull;

  /// The calculated dates for [academicYear] (`YYYY/YY`, for example
  /// `2026/27`), or null when the year is not valid (the second part must be
  /// the first year plus one).
  SemesterDates? datesFor(String academicYear) {
    final match = RegExp(r'^(\d{4})/(\d{2})$').firstMatch(academicYear.trim());
    if (match == null) return null;
    final first = int.parse(match.group(1)!);
    final second = int.parse(match.group(2)!);
    if (second != (first + 1) % 100) return null;
    return switch (this) {
      Semester.semester1 => SemesterDates(
        DateTime.utc(first, 9, 15),
        DateTime.utc(first, 12, 15),
      ),
      Semester.semester2 => SemesterDates(
        DateTime.utc(first + 1, 1, 15),
        DateTime.utc(first + 1, 4, 15),
      ),
    };
  }
}

/// A start and an end date (UTC midnight, no time zone shift).
final class SemesterDates {
  const SemesterDates(this.start, this.end);

  final DateTime start;
  final DateTime end;

  @override
  bool operator ==(Object other) =>
      other is SemesterDates && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
