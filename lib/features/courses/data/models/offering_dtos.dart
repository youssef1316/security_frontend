import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/offering_summary.dart';

part 'offering_dtos.freezed.dart';
part 'offering_dtos.g.dart';

/// One item of `GET /api/student/offerings`. `startDate` and `endDate` are
/// `yyyy-MM-dd` (a .NET `DateOnly`).
@freezed
abstract class StudentOfferingDto with _$StudentOfferingDto {
  const StudentOfferingDto._();

  const factory StudentOfferingDto({
    required String offeringId,
    required String courseId,
    required String courseCode,
    required String courseTitle,
    required String academicYear,
    required String term,
    required String startDate,
    required String endDate,
    required String enrolmentStatus,
    required bool readOnly,
  }) = _StudentOfferingDto;

  factory StudentOfferingDto.fromJson(Map<String, dynamic> json) =>
      _$StudentOfferingDtoFromJson(json);

  OfferingSummary toEntity() => OfferingSummary(
    offeringId: offeringId,
    courseId: courseId,
    courseCode: courseCode,
    courseTitle: courseTitle,
    academicYear: academicYear,
    term: term,
    startDate: DateOnly.parse(startDate),
    endDate: DateOnly.parse(endDate),
    readOnly: readOnly,
    enrolmentStatus: enrolmentStatus,
  );
}

/// One item of `GET /api/staff/offerings`.
@freezed
abstract class StaffOfferingDto with _$StaffOfferingDto {
  const StaffOfferingDto._();

  const factory StaffOfferingDto({
    required String offeringId,
    required String courseId,
    required String courseCode,
    required String courseTitle,
    required String academicYear,
    required String term,
    required String startDate,
    required String endDate,
    @Default(<String>[]) List<String> roles,
  }) = _StaffOfferingDto;

  factory StaffOfferingDto.fromJson(Map<String, dynamic> json) =>
      _$StaffOfferingDtoFromJson(json);

  OfferingSummary toEntity() => OfferingSummary(
    offeringId: offeringId,
    courseId: courseId,
    courseCode: courseCode,
    courseTitle: courseTitle,
    academicYear: academicYear,
    term: term,
    startDate: DateOnly.parse(startDate),
    endDate: DateOnly.parse(endDate),
    roles: List.unmodifiable(roles),
  );
}

/// One item of `GET /api/director/offerings` (also the answer of
/// `POST /api/courses/{courseId}/offerings`): `{id, courseId, courseCode,
/// courseTitle, academicYear, term, startDate, endDate}`. The offering id is
/// `id` here, not `offeringId`.
@freezed
abstract class DirectedOfferingDto with _$DirectedOfferingDto {
  const DirectedOfferingDto._();

  const factory DirectedOfferingDto({
    required String id,
    required String courseId,
    required String courseCode,
    required String courseTitle,
    required String academicYear,
    required String term,
    required String startDate,
    required String endDate,
  }) = _DirectedOfferingDto;

  factory DirectedOfferingDto.fromJson(Map<String, dynamic> json) =>
      _$DirectedOfferingDtoFromJson(json);

  OfferingSummary toEntity() => OfferingSummary(
    offeringId: id,
    courseId: courseId,
    courseCode: courseCode,
    courseTitle: courseTitle,
    academicYear: academicYear,
    term: term,
    startDate: DateOnly.parse(startDate),
    endDate: DateOnly.parse(endDate),
  );
}
