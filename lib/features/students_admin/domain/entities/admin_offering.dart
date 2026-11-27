/// What a Students Admin sees of an offering: code, title, year and term. No
/// dates, no director, no content (`GET /api/students-admin/offerings`).
final class AdminOffering {
  const AdminOffering({
    required this.id,
    required this.courseCode,
    required this.courseTitle,
    required this.academicYear,
    required this.term,
  });

  final String id;
  final String courseCode;
  final String courseTitle;
  final String academicYear;
  final String term;
}
