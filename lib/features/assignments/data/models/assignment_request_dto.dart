import '../../domain/entities/assignment_input.dart';

/// The body of `POST` and `PUT /api/offerings/{id}/assignments[/{a}]`:
/// exactly `{title, instructions, dueAt, maxMark}`. Nothing else is client
/// settable (the offering is in the path), so nothing else is here.
final class AssignmentRequestDto {
  const AssignmentRequestDto({
    required this.title,
    required this.instructions,
    required this.dueAt,
    required this.maxMark,
  });

  factory AssignmentRequestDto.fromInput(AssignmentInput input) =>
      AssignmentRequestDto(
        title: input.title,
        instructions: input.instructions,
        dueAt: input.dueAt.toUtc().toIso8601String(),
        maxMark: input.maxMark,
      );

  final String title;
  final String? instructions;

  /// UTC ISO 8601.
  final String dueAt;
  final double maxMark;

  Map<String, Object?> toJson() => {
    'title': title,
    'instructions': instructions,
    'dueAt': dueAt,
    'maxMark': maxMark,
  };
}
