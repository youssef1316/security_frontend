import 'package:flutter/foundation.dart';

/// A global announcement. The text is plain: it is only ever shown with
/// `Text`.
@immutable
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.publishedAt,
    this.offeringId,
    this.authorName,
  });

  final String id;

  /// Null for a global announcement.
  final String? offeringId;
  final String title;
  final String body;
  final String? authorName;
  final DateTime publishedAt;

  @override
  bool operator ==(Object other) =>
      other is Announcement &&
      other.id == id &&
      other.offeringId == offeringId &&
      other.title == title &&
      other.body == body &&
      other.authorName == authorName &&
      other.publishedAt == publishedAt;

  @override
  int get hashCode =>
      Object.hash(id, offeringId, title, body, authorName, publishedAt);
}
