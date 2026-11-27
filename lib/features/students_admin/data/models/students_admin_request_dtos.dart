import '../../domain/entities/enrolment_status.dart';

/// The body of `POST /api/students-admin/offerings/{offeringId}/enrolments`:
/// exactly `{studentId}`. The offering is in the path, the enroller is the
/// signed-in user and the first status is set by the server, so there is no
/// `offeringId`, `enrolledBy` or `status`.
final class EnrolStudentRequestDto {
  const EnrolStudentRequestDto({required this.studentId});

  final String studentId;

  Map<String, Object?> toJson() => {'studentId': studentId};
}

/// The body of `PATCH /api/students-admin/enrolments/{enrolmentId}`: exactly
/// `{status}` with the API spelling (`active`, `withdrawn`, `completed`).
final class ChangeEnrolmentStatusRequestDto {
  const ChangeEnrolmentStatusRequestDto({required this.status});

  factory ChangeEnrolmentStatusRequestDto.fromStatus(EnrolmentStatus status) =>
      ChangeEnrolmentStatusRequestDto(status: status.apiName);

  final String status;

  Map<String, Object?> toJson() => {'status': status};
}
