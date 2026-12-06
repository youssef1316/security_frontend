/// One weekly segment of an offering: its number (1 to the week count) and its
/// calendar dates (UTC midnight, no time zone shift).
final class OfferingWeek {
  const OfferingWeek({
    required this.number,
    required this.startDate,
    required this.endDate,
  });

  final int number;
  final DateTime startDate;
  final DateTime endDate;
}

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
    this.passingGrade = defaultPassingGrade,
    this.weekCount = 12,
    this.weeks = const [],
    this.readOnly = false,
    this.enrolmentStatus,
    this.roles = const [],
  });

  /// The passing grade the server uses when none is sent (50).
  static const double defaultPassingGrade = 50;

  final String offeringId;
  final String courseId;
  final String courseCode;
  final String courseTitle;
  final String academicYear;
  final String term;

  /// Calendar dates (UTC midnight, no time zone shift).
  final DateTime startDate;
  final DateTime endDate;

  /// The total (0 to 100) a student needs to complete the course.
  final double passingGrade;

  /// The number of weekly segments (12) and their dates.
  final int weekCount;
  final List<OfferingWeek> weeks;

  /// A completed enrolment: the student can read but not submit.
  final bool readOnly;

  /// Students only (`Active` or `Completed`).
  final String? enrolmentStatus;

  /// A student whose enrolment is completed (they passed the course).
  bool get isCompleted => enrolmentStatus?.toLowerCase() == 'completed';

  /// Staff only (`TA`, `Lecturer`).
  final List<String> roles;
}
