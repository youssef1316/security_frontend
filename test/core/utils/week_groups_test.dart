import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/utils/week_groups.dart';

void main() {
  group('groupByWeek', () {
    test('groups by week in order, then General last', () {
      final items = [
        ('a', null),
        ('b', 3),
        ('c', 1),
        ('d', 3),
        ('e', 12),
        ('f', null),
      ];
      final groups = groupByWeek<(String, int?)>(items, (i) => i.$2);
      expect([for (final g in groups) g.week], [1, 3, 12, null]);
      expect([for (final i in groups[1].items) i.$1], ['b', 'd']);
      expect([for (final i in groups.last.items) i.$1], ['a', 'f']);
      expect(groups.last.isGeneral, isTrue);
      expect(groups.first.isGeneral, isFalse);
    });

    test('weeks without items are left out', () {
      final groups = groupByWeek<int>([5], (w) => w);
      expect(groups, hasLength(1));
      expect(groups.single.week, 5);
    });

    test('no items give no groups', () {
      expect(groupByWeek<int?>(const [], (w) => w), isEmpty);
    });

    test('a week outside 1..12 goes to General, never a made-up week', () {
      final groups = groupByWeek<int>([0, 13, -1, 2], (w) => w);
      expect([for (final g in groups) g.week], [2, null]);
      expect(groups.last.items, [0, 13, -1]);
    });

    test('items keep their order inside a week', () {
      final groups = groupByWeek<String>(['z', 'a', 'm'], (_) => 4);
      expect(groups.single.items, ['z', 'a', 'm']);
    });

    test('a different week count is honoured', () {
      final groups = groupByWeek<int>([13, 14], (w) => w, weekCount: 14);
      expect([for (final g in groups) g.week], [13, 14]);
    });
  });

  test('weekLabel', () {
    expect(weekLabel(1), 'Week 1');
    expect(weekLabel(12), 'Week 12');
    expect(weekLabel(null), 'General');
  });
}
