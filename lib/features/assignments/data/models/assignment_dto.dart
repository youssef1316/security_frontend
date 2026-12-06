import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/assignment.dart';

part 'assignment_dto.freezed.dart';
part 'assignment_dto.g.dart';

/// One item of `GET /api/offerings/{id}/assignments`:
/// `{id, offeringId, title, instructions, dueAt, maxMark, createdAt,
/// updatedAt, isGraded, weightPercent, weekNumber}`. `maxMark` and
/// `weightPercent` are JSON numbers (a .NET `decimal`).
@freezed
abstract class AssignmentDto with _$AssignmentDto {
  const AssignmentDto._();

  const factory AssignmentDto({
    required String id,
    required String offeringId,
    required String title,
    String? instructions,
    required String dueAt,
    required double maxMark,
    required String createdAt,
    required String updatedAt,
    @Default(false) bool isGraded,
    double? weightPercent,
    int? weekNumber,
  }) = _AssignmentDto;

  factory AssignmentDto.fromJson(Map<String, dynamic> json) =>
      _$AssignmentDtoFromJson(json);

  Assignment toEntity() => Assignment(
    id: id,
    offeringId: offeringId,
    title: title,
    instructions: instructions,
    dueAt: parseApiDateTime(dueAt),
    maxMark: maxMark,
    createdAt: parseApiDateTime(createdAt),
    updatedAt: parseApiDateTime(updatedAt),
    isGraded: isGraded,
    weightPercent: weightPercent,
    weekNumber: weekNumber,
  );
}
