/// How many draft grades an assignment has, and how many students still have
/// no grade on their latest submission, from a bounded scan of its
/// submissions. When the scan hit its limit, [atLeast] is true and both
/// numbers are only lower bounds ("at least N").
///
/// "Publish all" needs at least one draft and no ungraded submission (the
/// server answers `409 grade.ungraded_submissions` otherwise).
final class DraftCount {
  const DraftCount({
    required this.count,
    this.ungraded = 0,
    this.atLeast = false,
  });

  /// Draft grades (not published yet).
  final int count;

  /// Students whose latest submission has no grade at all.
  final int ungraded;
  final bool atLeast;

  /// True when some submission still has no grade.
  bool get hasUngraded => ungraded > 0;

  /// Whether "Publish all" may be offered: something to publish, and nothing
  /// ungraded.
  bool get canPublishAll => count > 0 && !hasUngraded;

  @override
  bool operator ==(Object other) =>
      other is DraftCount &&
      other.count == count &&
      other.ungraded == ungraded &&
      other.atLeast == atLeast;

  @override
  int get hashCode => Object.hash(count, ungraded, atLeast);

  @override
  String toString() =>
      'DraftCount($count, ungraded: $ungraded, atLeast: $atLeast)';
}
