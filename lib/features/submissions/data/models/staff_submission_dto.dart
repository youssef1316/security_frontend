import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../../grades/data/models/grade_dto.dart';
import '../../domain/entities/staff_submission.dart';

part 'staff_submission_dto.freezed.dart';
part 'staff_submission_dto.g.dart';

/// One item of `GET /api/offerings/{o}/assignments/{a}/submissions`: `{id,
/// assignmentId, studentId, studentName, studentUniversityId, attemptNo,
/// originalFilename, contentType, sizeBytes, sha256, submittedAt, isLate,
/// grade}`. `grade` is null or a grade with its `etag`.
@freezed
abstract class StaffSubmissionDto with _$StaffSubmissionDto {
  const StaffSubmissionDto._();

  const factory StaffSubmissionDto({
    required String id,
    required String assignmentId,
    required String studentId,
    required String studentName,
    String? studentUniversityId,
    required int attemptNo,
    required String originalFilename,
    required String contentType,
    required int sizeBytes,
    required String sha256,
    required String submittedAt,
    required bool isLate,
    GradeDto? grade,
  }) = _StaffSubmissionDto;

  factory StaffSubmissionDto.fromJson(Map<String, dynamic> json) =>
      _$StaffSubmissionDtoFromJson(json);

  StaffSubmission toEntity() => StaffSubmission(
    id: id,
    assignmentId: assignmentId,
    studentId: studentId,
    studentName: studentName,
    studentUniversityId: studentUniversityId,
    attemptNo: attemptNo,
    originalFilename: originalFilename,
    contentType: contentType,
    sizeBytes: sizeBytes,
    sha256: sha256,
    submittedAt: parseApiDateTime(submittedAt),
    isLate: isLate,
    grade: grade?.toEntity(),
  );
}
