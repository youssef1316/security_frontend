import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/department.dart';
import '../../domain/entities/director_assignment.dart';
import '../../domain/entities/staff.dart';

part 'director_dtos.freezed.dart';
part 'director_dtos.g.dart';

/// One programme of `GET /api/departments`: `{id, code, name}`.
@freezed
abstract class ProgrammeDto with _$ProgrammeDto {
  const ProgrammeDto._();

  const factory ProgrammeDto({
    required String id,
    required String code,
    required String name,
  }) = _ProgrammeDto;

  factory ProgrammeDto.fromJson(Map<String, dynamic> json) =>
      _$ProgrammeDtoFromJson(json);

  Programme toEntity() => Programme(id: id, code: code, name: name);
}

/// One department of `GET /api/departments`: `{id, code, name, programmes}`.
@freezed
abstract class DepartmentDto with _$DepartmentDto {
  const DepartmentDto._();

  const factory DepartmentDto({
    required String id,
    required String code,
    required String name,
    @Default(<ProgrammeDto>[]) List<ProgrammeDto> programmes,
  }) = _DepartmentDto;

  factory DepartmentDto.fromJson(Map<String, dynamic> json) =>
      _$DepartmentDtoFromJson(json);

  Department toEntity() => Department(
    id: id,
    code: code,
    name: name,
    programmes: List.unmodifiable(programmes.map((p) => p.toEntity())),
  );
}

/// The answer of `POST /api/courses`: `{id, departmentId, programmeId, code,
/// title, credits, description}`. Only `id` and `code` are used.
@freezed
abstract class CourseDto with _$CourseDto {
  const CourseDto._();

  const factory CourseDto({
    required String id,
    required String code,
    String? departmentId,
    String? programmeId,
    String? title,
    int? credits,
    String? description,
  }) = _CourseDto;

  factory CourseDto.fromJson(Map<String, dynamic> json) =>
      _$CourseDtoFromJson(json);

  CreatedCourse toEntity() => CreatedCourse(id: id, code: code);
}

/// One item of `GET /api/director/offerings/{id}/assignments` (D98): `{id,
/// offeringId, title, dueAt, maxMark}`. No instructions. `maxMark` is a JSON
/// number (a .NET `decimal`).
@freezed
abstract class DirectorAssignmentDto with _$DirectorAssignmentDto {
  const DirectorAssignmentDto._();

  const factory DirectorAssignmentDto({
    required String id,
    required String offeringId,
    required String title,
    required String dueAt,
    required double maxMark,
  }) = _DirectorAssignmentDto;

  factory DirectorAssignmentDto.fromJson(Map<String, dynamic> json) =>
      _$DirectorAssignmentDtoFromJson(json);

  DirectorAssignment toEntity() => DirectorAssignment(
    id: id,
    offeringId: offeringId,
    title: title,
    dueAt: parseApiDateTime(dueAt),
    maxMark: maxMark,
  );
}

/// One row of `GET /api/offerings/{id}/staff`: `{userId, fullName,
/// universityId, role, validFrom, validUntil}`. No email.
@freezed
abstract class StaffMemberDto with _$StaffMemberDto {
  const StaffMemberDto._();

  const factory StaffMemberDto({
    required String userId,
    required String fullName,
    String? universityId,
    required String role,
    required String validFrom,
    String? validUntil,
  }) = _StaffMemberDto;

  factory StaffMemberDto.fromJson(Map<String, dynamic> json) =>
      _$StaffMemberDtoFromJson(json);

  /// An unknown role throws a `FormatException` (a `ServerFailure`): the list
  /// only holds TA and Lecturer rows, and a guess could mislabel someone.
  StaffMember toEntity() => StaffMember(
    userId: userId,
    fullName: fullName,
    universityId: universityId,
    role:
        StaffRole.fromApi(role) ??
        (throw FormatException('Unknown staff role', role)),
    validFrom: parseApiDateTime(validFrom),
    validUntil: validUntil == null ? null : parseApiDateTime(validUntil!),
  );
}

/// One item of `GET /api/staff-directory`: `{id, fullName, universityId}`.
@freezed
abstract class StaffDirectoryEntryDto with _$StaffDirectoryEntryDto {
  const StaffDirectoryEntryDto._();

  const factory StaffDirectoryEntryDto({
    required String id,
    required String fullName,
    String? universityId,
  }) = _StaffDirectoryEntryDto;

  factory StaffDirectoryEntryDto.fromJson(Map<String, dynamic> json) =>
      _$StaffDirectoryEntryDtoFromJson(json);

  StaffDirectoryEntry toEntity() => StaffDirectoryEntry(
    id: id,
    fullName: fullName,
    universityId: universityId,
  );
}
