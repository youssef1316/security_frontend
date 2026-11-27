import '../../domain/entities/grade_edit.dart';

/// The body of `PATCH .../submissions/{id}/grade`: only the keys that
/// changed, so `{mark}`, `{feedback}` or `{mark, feedback}`. An empty feedback
/// is `""` (it clears the feedback). The grade version is NOT here: it is the
/// `If-Match` header. Nothing else is client settable.
final class EditGradeRequestDto {
  const EditGradeRequestDto({this.mark, this.feedback});

  factory EditGradeRequestDto.fromEdit(GradeEdit edit) =>
      EditGradeRequestDto(mark: edit.mark, feedback: edit.feedback);

  final double? mark;
  final String? feedback;

  Map<String, Object?> toJson() => {
    if (mark != null) 'mark': mark,
    if (feedback != null) 'feedback': feedback,
  };
}
