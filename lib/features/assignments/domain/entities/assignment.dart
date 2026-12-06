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
    this.isGraded = false,
    this.weightPercent,
    this.weekNumber,
  });

  final String id;
  final String offeringId;
  final String title;
  final String? instructions;
  final DateTime dueAt;
  final double maxMark;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// A graded assignment counts towards the course total with its
  /// [weightPercent]. An ungraded one (weight null) never does.
  final bool isGraded;

  /// 0 to 100 (above 0) when graded, null when ungraded.
  final double? weightPercent;

  /// The week (1 to 12) it belongs to, or null for "General".
  final int? weekNumber;

  /// True when [now] is after the due date.
  bool isOverdueAt(DateTime now) => now.isAfter(dueAt);
}
