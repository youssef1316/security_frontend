import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/submission_grade.dart';

part 'grade_dto.freezed.dart';
part 'grade_dto.g.dart';

/// A grade as staff get it (`PUT`, publish, and inside the staff submissions
/// list): `{id, submissionId, mark, feedback, status, gradedBy, updatedAt,
/// releasedAt, etag}`. `gradedBy` is not read: nothing in the UI needs it.
/// `mark` is a JSON number (a .NET `decimal`).
@freezed
abstract class GradeDto with _$GradeDto {
  const GradeDto._();

  const factory GradeDto({
    required String id,
    required String submissionId,
    required double mark,
    String? feedback,
    required String status,
    required String updatedAt,
    String? releasedAt,
    required String etag,
  }) = _GradeDto;

  factory GradeDto.fromJson(Map<String, dynamic> json) =>
      _$GradeDtoFromJson(json);

  /// An unknown status throws a `FormatException` (a `ServerFailure`), never a
  /// guess: a wrong guess could show a draft as published.
  SubmissionGrade toEntity() => SubmissionGrade(
    id: id,
    submissionId: submissionId,
    mark: mark,
    feedback: feedback,
    status: _status(status),
    updatedAt: parseApiDateTime(updatedAt),
    releasedAt: releasedAt == null ? null : parseApiDateTime(releasedAt!),
    etag: etag,
  );

  static GradeStatus _status(String value) => switch (value.toLowerCase()) {
    'draft' => GradeStatus.draft,
    'published' => GradeStatus.published,
    _ => throw FormatException('Unknown grade status', value),
  };
}
