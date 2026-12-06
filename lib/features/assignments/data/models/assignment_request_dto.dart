import '../../domain/entities/assignment_input.dart';

/// The body of `POST` and `PUT /api/offerings/{id}/assignments[/{a}]`:
/// exactly `{title, instructions, dueAt, maxMark, isGraded, weightPercent,
/// weekNumber}`. Nothing else is client settable (the offering is in the
/// path), so nothing else is here. `weightPercent` is null when ungraded.
final class AssignmentRequestDto {
  const AssignmentRequestDto({
    required this.title,
    required this.instructions,
    required this.dueAt,
    required this.maxMark,
    required this.isGraded,
    required this.weightPercent,
    required this.weekNumber,
  });

  factory AssignmentRequestDto.fromInput(AssignmentInput input) =>
      AssignmentRequestDto(
        title: input.title,
        instructions: input.instructions,
        dueAt: input.dueAt.toUtc().toIso8601String(),
        maxMark: input.maxMark,
        isGraded: input.isGraded,
        // Never a weight on an ungraded assignment.
        weightPercent: input.isGraded ? input.weightPercent : null,
        weekNumber: input.weekNumber,
      );

  final String title;
  final String? instructions;

  /// UTC ISO 8601.
  final String dueAt;
  final double maxMark;
  final bool isGraded;
  final double? weightPercent;
  final int? weekNumber;

  Map<String, Object?> toJson() => {
    'title': title,
    'instructions': instructions,
    'dueAt': dueAt,
    'maxMark': maxMark,
    'isGraded': isGraded,
    'weightPercent': weightPercent,
    'weekNumber': weekNumber,
  };
}
