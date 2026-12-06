import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/ui/widgets/week_pattern.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/week_groups.dart';
import '../../courses_strings.dart';

/// One week of the weeks grid: a header ("Week 3"), a decorative pattern,
/// then the dates and how many materials and assignments it holds. The whole
/// card is one button that opens the week. [week] null is "General".
class WeekCard extends StatelessWidget {
  const WeekCard({
    super.key,
    required this.week,
    required this.onTap,
    this.startDate,
    this.endDate,
    this.materialCount,
    this.assignmentCount,
    this.isCurrent = false,
  });

  final int? week;
  final VoidCallback onTap;

  /// Calendar dates of the week (null for "General" or when unknown).
  final DateTime? startDate;
  final DateTime? endDate;

  /// Null while the lists are still loading (no count is shown yet).
  final int? materialCount;
  final int? assignmentCount;

  /// Today falls inside this week.
  final bool isCurrent;

  String get _title =>
      week == null ? CoursesStrings.generalWeekTitle : weekLabel(week);

  String? get _dates {
    final start = startDate;
    final end = endDate;
    if (start == null || end == null) return null;
    return '${DateOnly.display(start)} – ${DateOnly.display(end)}';
  }

  String? get _counts {
    final m = materialCount;
    final a = assignmentCount;
    if (m == null || a == null) return null;
    if (m == 0 && a == 0) return CoursesStrings.weekEmpty;
    return [
      if (m > 0) CoursesStrings.materialCount(m),
      if (a > 0) CoursesStrings.assignmentCount(a),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dates = _dates;
    final counts = _counts;
    final subtitle = week == null ? CoursesStrings.generalWeekHint : dates;
    final label = [
      _title,
      if (isCurrent) CoursesStrings.thisWeek,
      ?subtitle,
      ?counts,
    ].join(', ');

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        elevation: isCurrent ? 3 : 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isCurrent
              ? BorderSide(color: scheme.primary, width: 2)
              : BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: scheme.surfaceContainerHighest,
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isCurrent)
                      const StatusChip(
                        CoursesStrings.thisWeek,
                        tone: StatusTone.info,
                      ),
                  ],
                ),
              ),
              WeekPattern(week: week, height: 96),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (subtitle != null)
                      Text(subtitle, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      counts ?? ' ',
                      style: theme.textTheme.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
