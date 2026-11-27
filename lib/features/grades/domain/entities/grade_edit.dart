/// The changes a Course Director makes to a PUBLISHED grade. Only the fields
/// that changed are set: a null [mark] keeps the mark, a null [feedback] keeps
/// the feedback, and an empty [feedback] (`''`) clears it. The version (the
/// grade's `etag`) is not part of the body: it goes in the `If-Match` header.
final class GradeEdit {
  const GradeEdit({this.mark, this.feedback});

  final double? mark;
  final String? feedback;

  /// Nothing changed: the server answers `400` for such a body.
  bool get isEmpty => mark == null && feedback == null;
}
