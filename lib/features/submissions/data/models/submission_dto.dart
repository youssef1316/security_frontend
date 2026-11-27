import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/submission.dart';

part 'submission_dto.freezed.dart';
part 'submission_dto.g.dart';

/// One item of `GET /api/student/submissions` and the `201` body of a new
/// submission: `{id, offeringId, assignmentId, assignmentTitle, attemptNo,
/// originalFilename, contentType, sizeBytes, sha256, submittedAt, isLate}`.
/// There is no grade, mark or status field.
@freezed
abstract class SubmissionDto with _$SubmissionDto {
  const SubmissionDto._();

  const factory SubmissionDto({
    required String id,
    required String offeringId,
    required String assignmentId,
    required String assignmentTitle,
    required int attemptNo,
    required String originalFilename,
    required String contentType,
    required int sizeBytes,
    required String sha256,
    required String submittedAt,
    required bool isLate,
  }) = _SubmissionDto;

  factory SubmissionDto.fromJson(Map<String, dynamic> json) =>
      _$SubmissionDtoFromJson(json);

  Submission toEntity() => Submission(
    id: id,
    offeringId: offeringId,
    assignmentId: assignmentId,
    assignmentTitle: assignmentTitle,
    attemptNo: attemptNo,
    originalFilename: originalFilename,
    contentType: contentType,
    sizeBytes: sizeBytes,
    sha256: sha256,
    submittedAt: parseApiDateTime(submittedAt),
    isLate: isLate,
  );
}
