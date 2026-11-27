import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/admin_offering.dart';
import '../../domain/entities/enrolment.dart';
import '../../domain/entities/enrolment_status.dart';
import '../../domain/entities/student_lookup_entry.dart';

part 'students_admin_dtos.freezed.dart';
part 'students_admin_dtos.g.dart';

/// One item of `GET /api/students-admin/offerings`: `{id, courseCode,
/// courseTitle, academicYear, term}`. Nothing else is read.
@freezed
abstract class AdminOfferingDto with _$AdminOfferingDto {
  const AdminOfferingDto._();

  const factory AdminOfferingDto({
    required String id,
    required String courseCode,
    required String courseTitle,
    required String academicYear,
    required String term,
  }) = _AdminOfferingDto;

  factory AdminOfferingDto.fromJson(Map<String, dynamic> json) =>
      _$AdminOfferingDtoFromJson(json);

  AdminOffering toEntity() => AdminOffering(
    id: id,
    courseCode: courseCode,
    courseTitle: courseTitle,
    academicYear: academicYear,
    term: term,
  );
}

/// One item of `GET /api/students-admin/offerings/{id}/enrolments`: `{id,
/// offeringId, studentId, fullName, universityId, status, enrolledAt}`. No
/// email.
@freezed
abstract class EnrolmentDto with _$EnrolmentDto {
  const EnrolmentDto._();

  const factory EnrolmentDto({
    required String id,
    required String offeringId,
    required String studentId,
    required String fullName,
    String? universityId,
    required String status,
    required String enrolledAt,
  }) = _EnrolmentDto;

  factory EnrolmentDto.fromJson(Map<String, dynamic> json) =>
      _$EnrolmentDtoFromJson(json);

  /// An unknown status throws a `FormatException` (a `ServerFailure`): a
  /// guess could show the wrong moves for the row.
  Enrolment toEntity() => Enrolment(
    id: id,
    offeringId: offeringId,
    studentId: studentId,
    fullName: fullName,
    universityId: universityId,
    status:
        EnrolmentStatus.fromApi(status) ??
        (throw FormatException('Unknown enrolment status', status)),
    enrolledAt: parseApiDateTime(enrolledAt),
  );
}

/// One item of `GET /api/students-admin/students`: `{id, fullName,
/// universityId}`.
@freezed
abstract class StudentLookupEntryDto with _$StudentLookupEntryDto {
  const StudentLookupEntryDto._();

  const factory StudentLookupEntryDto({
    required String id,
    required String fullName,
    String? universityId,
  }) = _StudentLookupEntryDto;

  factory StudentLookupEntryDto.fromJson(Map<String, dynamic> json) =>
      _$StudentLookupEntryDtoFromJson(json);

  StudentLookupEntry toEntity() => StudentLookupEntry(
    id: id,
    fullName: fullName,
    universityId: universityId,
  );
}
