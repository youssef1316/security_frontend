/// One offering of the signed-in user, from the list they came from: the
/// student list (`GET /api/student/offerings`) or the staff list
/// (`GET /api/staff/offerings`). There is no "get one offering" route.
final class OfferingSummary {
  const OfferingSummary({
    required this.offeringId,
    required this.courseId,
    required this.courseCode,
    required this.courseTitle,
    required this.academicYear,
    required this.term,
    required this.startDate,
    required this.endDate,
    this.readOnly = false,
    this.enrolmentStatus,
    this.roles = const [],
  });

  final String offeringId;
  final String courseId;
  final String courseCode;
  final String courseTitle;
  final String academicYear;
  final String term;

  /// Calendar dates (UTC midnight, no time zone shift).
  final DateTime startDate;
  final DateTime endDate;

  /// A completed enrolment: the student can read but not submit.
  final bool readOnly;

  /// Students only (`Active` or `Completed`).
  final String? enrolmentStatus;

  /// Staff only (`TA`, `Lecturer`).
  final List<String> roles;
}
