import '../../domain/entities/course.dart';
import '../../domain/entities/offering_input.dart';
import '../../domain/entities/staff.dart';

/// The body of `POST /api/courses`: exactly `{code, title, credits,
/// description, programmeId}`. The creator is the signed-in user (the server
/// sets `created_by`) and the department is the creator's own (the server
/// reads it from the profile), so there is no `createdBy` and no
/// `departmentId`.
final class CourseRequestDto {
  const CourseRequestDto({
    required this.code,
    required this.title,
    required this.credits,
    required this.description,
    required this.programmeId,
  });

  factory CourseRequestDto.fromInput(CourseInput input) => CourseRequestDto(
    code: input.code,
    title: input.title,
    credits: input.credits,
    description: input.description,
    programmeId: input.programmeId,
  );

  final String code;
  final String title;
  final int credits;
  final String? description;
  final String? programmeId;

  Map<String, Object?> toJson() => {
    'code': code,
    'title': title,
    'credits': credits,
    'description': description,
    'programmeId': programmeId,
  };
}

/// The body of `POST /api/courses/{courseId}/offerings`: `{academicYear,
/// term, passingGrade}` (`passingGrade` only when set). There are no dates:
/// the server calculates them from the year and the semester. The course is
/// in the path and the director is the signed-in user.
final class OfferingRequestDto {
  const OfferingRequestDto({
    required this.academicYear,
    required this.term,
    required this.passingGrade,
  });

  factory OfferingRequestDto.fromInput(OfferingInput input) =>
      OfferingRequestDto(
        academicYear: input.academicYear,
        term: input.semester.apiName,
        passingGrade: input.passingGrade,
      );

  final String academicYear;

  /// `Semester 1` or `Semester 2`.
  final String term;

  /// 0 to 100, or null (the server then uses 50).
  final double? passingGrade;

  Map<String, Object?> toJson() => {
    'academicYear': academicYear,
    'term': term,
    'passingGrade': ?passingGrade,
  };
}

/// The body of `PATCH /api/director/offerings/{offeringId}/passing-grade`:
/// exactly `{passingGrade}`.
final class PassingGradeRequestDto {
  const PassingGradeRequestDto(this.passingGrade);

  final double passingGrade;

  Map<String, Object?> toJson() => {'passingGrade': passingGrade};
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
