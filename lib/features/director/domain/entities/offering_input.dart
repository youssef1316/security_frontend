/// What the Course Director types in "Create offering". The course is in the
/// path and the director is the signed-in user.
final class OfferingInput {
  const OfferingInput({
    required this.academicYear,
    required this.term,
    required this.startDate,
    required this.endDate,
  });

  /// `YYYY/YY`.
  final String academicYear;
  final String term;

  /// Calendar dates (UTC midnight, no time zone shift).
  final DateTime startDate;
  final DateTime endDate;
}
