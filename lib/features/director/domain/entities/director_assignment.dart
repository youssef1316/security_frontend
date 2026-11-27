/// An assignment as the Course Director sees it (D98): enough to open its
/// submissions and to know the mark ceiling. No instructions. The title is
/// server text.
final class DirectorAssignment {
  const DirectorAssignment({
    required this.id,
    required this.offeringId,
    required this.title,
    required this.dueAt,
    required this.maxMark,
  });

  final String id;
  final String offeringId;
  final String title;
  final DateTime dueAt;
  final double maxMark;
}
