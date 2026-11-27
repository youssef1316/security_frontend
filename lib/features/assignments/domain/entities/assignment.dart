/// An assignment of an offering. Instructions and title are server text:
/// they are only ever shown with `Text`.
final class Assignment {
  const Assignment({
    required this.id,
    required this.offeringId,
    required this.title,
    required this.dueAt,
    required this.maxMark,
    required this.createdAt,
    required this.updatedAt,
    this.instructions,
  });

  final String id;
  final String offeringId;
  final String title;
  final String? instructions;
  final DateTime dueAt;
  final double maxMark;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// True when [now] is after the due date.
  bool isOverdueAt(DateTime now) => now.isAfter(dueAt);
}
