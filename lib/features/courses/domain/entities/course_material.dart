/// A course material, as the list shows it. There is no storage key and no
/// file name: a material has a title.
final class CourseMaterial {
  const CourseMaterial({
    required this.id,
    required this.offeringId,
    required this.title,
    required this.contentType,
    required this.sizeBytes,
    required this.sha256,
    required this.createdAt,
    this.visibleFrom,
  });

  final String id;
  final String offeringId;
  final String title;
  final String contentType;
  final int sizeBytes;
  final String sha256;
  final DateTime? visibleFrom;
  final DateTime createdAt;
}
