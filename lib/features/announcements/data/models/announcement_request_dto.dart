/// The body of `POST /api/offerings/{id}/announcements`: exactly
/// `{title, body}`. The offering is in the path, the author is the signed-in
/// user, so neither is sent.
final class AnnouncementRequestDto {
  const AnnouncementRequestDto({required this.title, required this.body});

  final String title;
  final String body;

  Map<String, Object?> toJson() => {'title': title, 'body': body};
}
