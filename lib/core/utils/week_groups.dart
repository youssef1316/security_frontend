/// The number of weekly segments of an offering (backend `WeekCount`).
const int defaultWeekCount = 12;

/// One section of a week-grouped list: [week] is 1 to the week count, or null
/// for the "General" section (content that belongs to no week).
final class WeekGroup<T> {
  const WeekGroup(this.week, this.items);

  final int? week;
  final List<T> items;

  bool get isGeneral => week == null;
}

/// Groups [items] by week: Week 1, Week 2, and so on in order, then "General"
/// (null) last. A group with no items is left out. Items keep their order
/// inside a group. A week outside 1..[weekCount] (a server value this client
/// does not know) goes to "General", never to a made-up week.
List<WeekGroup<T>> groupByWeek<T>(
  Iterable<T> items,
  int? Function(T item) weekOf, {
  int weekCount = defaultWeekCount,
}) {
  final byWeek = <int, List<T>>{};
  final general = <T>[];
  for (final item in items) {
    final week = weekOf(item);
    if (week == null || week < 1 || week > weekCount) {
      general.add(item);
    } else {
      byWeek.putIfAbsent(week, () => <T>[]).add(item);
    }
  }
  return List<WeekGroup<T>>.unmodifiable([
    for (var week = 1; week <= weekCount; week++)
      if (byWeek[week] case final list?)
        WeekGroup<T>(week, List<T>.unmodifiable(list)),
    if (general.isNotEmpty) WeekGroup<T>(null, List<T>.unmodifiable(general)),
  ]);
}

/// The heading of a group: `Week 3`, or `General`.
String weekLabel(int? week) => week == null ? 'General' : 'Week $week';

/// The items of one section: [week] 1 to [weekCount], or null for "General".
/// Uses the same rule as [groupByWeek]: an unknown week counts as "General".
List<T> itemsInWeek<T>(
  Iterable<T> items,
  int? Function(T item) weekOf,
  int? week, {
  int weekCount = defaultWeekCount,
}) {
  int? sectionOf(T item) {
    final w = weekOf(item);
    return w == null || w < 1 || w > weekCount ? null : w;
  }

  return List<T>.unmodifiable(items.where((item) => sectionOf(item) == week));
}
