import '../../../../core/utils/date_format.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/offering_input.dart';
import '../../domain/entities/staff.dart';

/// The body of `POST /api/courses`: exactly `{code, title, credits,
/// description, departmentId, programmeId}`. The creator is the signed-in
/// user (the server sets `created_by`), so there is no `createdBy`.
final class CourseRequestDto {
  const CourseRequestDto({
    required this.code,
    required this.title,
    required this.credits,
    required this.description,
    required this.departmentId,
    required this.programmeId,
  });

  factory CourseRequestDto.fromInput(CourseInput input) => CourseRequestDto(
    code: input.code,
    title: input.title,
    credits: input.credits,
    description: input.description,
    departmentId: input.departmentId,
    programmeId: input.programmeId,
  );

  final String code;
  final String title;
  final int credits;
  final String? description;
  final String departmentId;
  final String? programmeId;

  Map<String, Object?> toJson() => {
    'code': code,
    'title': title,
    'credits': credits,
    'description': description,
    'departmentId': departmentId,
    'programmeId': programmeId,
  };
}

/// The body of `POST /api/courses/{courseId}/offerings`: exactly
/// `{academicYear, term, startDate, endDate}`. The dates are .NET `DateOnly`
/// values (`yyyy-MM-dd`). The course is in the path and the director is the
/// signed-in user.
final class OfferingRequestDto {
  const OfferingRequestDto({
    required this.academicYear,
    required this.term,
    required this.startDate,
    required this.endDate,
  });

  factory OfferingRequestDto.fromInput(OfferingInput input) =>
      OfferingRequestDto(
        academicYear: input.academicYear,
        term: input.term,
        startDate: DateOnly.format(input.startDate),
        endDate: DateOnly.format(input.endDate),
      );

  final String academicYear;
  final String term;

  /// `yyyy-MM-dd`.
  final String startDate;
  final String endDate;

  Map<String, Object?> toJson() => {
    'academicYear': academicYear,
    'term': term,
    'startDate': startDate,
    'endDate': endDate,
  };
}

/// The body of `POST /api/offerings/{offeringId}/staff`: exactly `{userId,
/// role, validUntil}`. The assigner is the signed-in user (the server sets
/// `assignedBy`), so there is no `assignedBy`.
final class StaffAssignmentRequestDto {
  const StaffAssignmentRequestDto({
    required this.userId,
    required this.role,
    required this.validUntil,
  });

  factory StaffAssignmentRequestDto.fromInput(StaffAssignmentInput input) =>
      StaffAssignmentRequestDto(
        userId: input.userId,
        role: input.role.apiName,
        validUntil: input.validUntil?.toUtc().toIso8601String(),
      );

  final String userId;
  final String role;

  /// UTC ISO 8601, or null.
  final String? validUntil;

  Map<String, Object?> toJson() => {
    'userId': userId,
    'role': role,
    'validUntil': validUntil,
  };
}
