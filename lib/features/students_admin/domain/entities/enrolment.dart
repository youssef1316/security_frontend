import 'enrolment_status.dart';

/// A student's place on an offering: name, university id and status. No
/// email. Names are server text.
final class Enrolment {
  const Enrolment({
    required this.id,
    required this.offeringId,
    required this.studentId,
    required this.fullName,
    required this.status,
    required this.enrolledAt,
    this.universityId,
  });

  final String id;
  final String offeringId;
  final String studentId;
  final String fullName;
  final String? universityId;
  final EnrolmentStatus status;

  /// UTC. Shown in local time.
  final DateTime enrolledAt;
}
