import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/student_grade.dart';

part 'student_grade_dto.freezed.dart';
part 'student_grade_dto.g.dart';

/// One item of `GET /api/student/grades`: `{submissionId, offeringId,
/// assignmentId, assignmentTitle, attemptNo, mark, maxMark, feedback,
/// releasedAt}`. `mark` and `maxMark` are JSON numbers (a .NET `decimal`).
@freezed
abstract class StudentGradeDto with _$StudentGradeDto {
  const StudentGradeDto._();

  const factory StudentGradeDto({
    required String submissionId,
    required String offeringId,
    required String assignmentId,
    required String assignmentTitle,
    required int attemptNo,
    required double mark,
    required double maxMark,
    String? feedback,
    required String releasedAt,
  }) = _StudentGradeDto;

  factory StudentGradeDto.fromJson(Map<String, dynamic> json) =>
      _$StudentGradeDtoFromJson(json);

  StudentGrade toEntity() => StudentGrade(
    submissionId: submissionId,
    offeringId: offeringId,
    assignmentId: assignmentId,
    assignmentTitle: assignmentTitle,
    attemptNo: attemptNo,
    mark: mark,
    maxMark: maxMark,
    feedback: feedback,
    releasedAt: parseApiDateTime(releasedAt),
  );
}
