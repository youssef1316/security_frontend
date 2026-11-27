/// How many draft grades an assignment has, from a bounded scan of its
/// submissions. When the scan hit its limit, [atLeast] is true and [count] is
/// only a lower bound ("at least N").
final class DraftCount {
  const DraftCount({required this.count, this.atLeast = false});

  final int count;
  final bool atLeast;

  @override
  bool operator ==(Object other) =>
      other is DraftCount && other.count == count && other.atLeast == atLeast;

  @override
  int get hashCode => Object.hash(count, atLeast);

  @override
  String toString() => 'DraftCount($count, atLeast: $atLeast)';
}
