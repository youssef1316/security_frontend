import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/utils/date_format.dart';
import '../../domain/entities/gradebook.dart';

part 'gradebook_dto.freezed.dart';
part 'gradebook_dto.g.dart';

/// `GET /api/offerings/{offeringId}/gradebook`: `{offeringId, passingGrade,
/// assignments, students}`. Numbers are JSON numbers (a .NET `decimal`).
/// `students` is the usual paged shape. Enums arrive as strings and stay
/// strings here: an unknown one is handled in the mapping, never thrown.
@freezed
abstract class GradebookDto with _$GradebookDto {
  const GradebookDto._();

  const factory GradebookDto({
    required String offeringId,
    required double passingGrade,
    required List<GradebookAssignmentDto> assignments,
    required GradebookStudentsDto students,
  }) = _GradebookDto;

  factory GradebookDto.fromJson(Map<String, dynamic> json) =>
      _$GradebookDtoFromJson(json);

  Gradebook toEntity() => Gradebook(
    offeringId: offeringId,
    passingGrade: passingGrade,
    assignments: List.unmodifiable(assignments.map((a) => a.toEntity())),
    students: students.toPaged(),
  );
}

@freezed
abstract class GradebookAssignmentDto with _$GradebookAssignmentDto {
  const GradebookAssignmentDto._();

  const factory GradebookAssignmentDto({
    required String id,
    required String title,
    required double maxMark,
    required bool isGraded,
    double? weightPercent,
    String? dueAt,
  }) = _GradebookAssignmentDto;

  factory GradebookAssignmentDto.fromJson(Map<String, dynamic> json) =>
      _$GradebookAssignmentDtoFromJson(json);

  GradebookAssignment toEntity() => GradebookAssignment(
    id: id,
    title: title,
    maxMark: maxMark,
    isGraded: isGraded,
    weightPercent: weightPercent,
    dueAt: dueAt == null ? null : parseApiDateTime(dueAt!),
  );
}

@freezed
abstract class GradebookCellDto with _$GradebookCellDto {
  const GradebookCellDto._();

  const factory GradebookCellDto({
    required String assignmentId,
    required String state,
    double? mark,
  }) = _GradebookCellDto;

  factory GradebookCellDto.fromJson(Map<String, dynamic> json) =>
      _$GradebookCellDtoFromJson(json);

  GradebookCell toEntity() => GradebookCell(
    assignmentId: assignmentId,
    state: _cellState(state),
    mark: mark,
  );
}

@freezed
abstract class GradebookStudentDto with _$GradebookStudentDto {
  const GradebookStudentDto._();

  const factory GradebookStudentDto({
    required String studentId,
    required String displayName,
    required List<GradebookCellDto> cells,
    double? overallPercent,
    @Default(false) bool isProvisional,
    String? result,
  }) = _GradebookStudentDto;

  factory GradebookStudentDto.fromJson(Map<String, dynamic> json) =>
      _$GradebookStudentDtoFromJson(json);

  GradebookStudent toEntity() => GradebookStudent(
    studentId: studentId,
    displayName: displayName,
    cells: [for (final c in cells) c.toEntity()],
    overallPercent: overallPercent,
    isProvisional: isProvisional,
    result: _result(result),
  );
}

/// The standard paged shape, with the students typed.
@freezed
abstract class GradebookStudentsDto with _$GradebookStudentsDto {
  const GradebookStudentsDto._();

  const factory GradebookStudentsDto({
    required List<GradebookStudentDto> items,
    required int page,
    required int pageSize,
    required int totalCount,
    required int totalPages,
  }) = _GradebookStudentsDto;

  factory GradebookStudentsDto.fromJson(Map<String, dynamic> json) =>
      _$GradebookStudentsDtoFromJson(json);

  Paged<GradebookStudent> toPaged() => Paged<GradebookStudent>(
    items: List.unmodifiable(items.map((s) => s.toEntity())),
    page: page,
    pageSize: pageSize,
    totalCount: totalCount,
    totalPages: totalPages,
  );
}

/// An unknown state is [GradebookCellState.unknown], not an error.
GradebookCellState _cellState(String value) => switch (value) {
  'Published' => GradebookCellState.published,
  'Draft' => GradebookCellState.draft,
  'AwaitingGrade' => GradebookCellState.awaitingGrade,
  'Missing' => GradebookCellState.missing,
  'NotDue' => GradebookCellState.notDue,
  _ => GradebookCellState.unknown,
};

/// An unknown or missing result shows no Pass/Fail chip.
GradebookResult? _result(String? value) => switch (value) {
  'Pass' => GradebookResult.pass,
  'Fail' => GradebookResult.fail,
  _ => null,
};
