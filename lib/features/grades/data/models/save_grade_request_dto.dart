import '../../domain/entities/grade_input.dart';

/// The body of `PUT .../submissions/{id}/grade`: exactly `{mark, feedback}`.
/// The grader, the status, the version and the maximum are never sent: the
/// server decides them.
final class SaveGradeRequestDto {
  const SaveGradeRequestDto({required this.mark, required this.feedback});

  factory SaveGradeRequestDto.fromInput(GradeInput input) =>
      SaveGradeRequestDto(mark: input.mark, feedback: input.feedback);

  final double mark;
  final String? feedback;

  Map<String, Object?> toJson() => {'mark': mark, 'feedback': feedback};
}
