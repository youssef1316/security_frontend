import '../semester.dart';

/// What the Course Director types in "Create offering". The course is in the
/// path and the director is the signed-in user. The dates are not sent: the
/// server calculates them from the year and the semester.
final class OfferingInput {
  const OfferingInput({
    required this.academicYear,
    required this.semester,
    this.passingGrade,
  });

  /// `YYYY/YY`.
  final String academicYear;
  final Semester semester;

  /// 0 to 100. Null leaves the choice to the server (it uses 50).
  final double? passingGrade;
}
