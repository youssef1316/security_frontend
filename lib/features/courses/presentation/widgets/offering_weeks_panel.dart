import '../../courses_strings.dart';
import '../../domain/entities/offering_summary.dart';

/// The text of a student's enrolment status: `Active` or `Completed`. Any
/// other value from the server is shown as it is (a fixed set of words, never
/// HTML).
String enrolmentStatusLabel(OfferingSummary summary) {
  if (summary.isCompleted) return CoursesStrings.completed;
  final status = summary.enrolmentStatus;
  if (status == null || status.isEmpty) return CoursesStrings.active;
  return status.toLowerCase() == 'active' ? CoursesStrings.active : status;
}
