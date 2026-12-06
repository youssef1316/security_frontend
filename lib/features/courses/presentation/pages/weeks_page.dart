import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/week_groups.dart';
import '../../../assignments/assignments_providers.dart';
import '../../../assignments/presentation/viewmodels/assignments_view_model.dart';
import '../../domain/entities/offering_summary.dart';
import '../viewmodels/materials_view_model.dart';
import '../widgets/offering_shell.dart';
import '../widgets/week_card.dart';

/// `/offerings/:offeringId/weeks`: one card per week (Week 1 to 12) with its
/// dates and how many materials and assignments it holds, then a "General"
/// card for content with no week. The current week is marked. A card opens
/// the week page (`/offerings/:offeringId/weeks/:week`).
class WeeksPage extends StatelessWidget {
  const WeeksPage({super.key, required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context) {
    return OfferingShell(
      offeringId: offeringId,
      tab: OfferingTab.weeks,
      builder: (context, offering) => _WeeksGrid(offering: offering),
    );
  }
}

/// One card of the grid: the week (null = General) and its dates.
typedef _Slot = ({int? week, DateTime? start, DateTime? end});

class _WeeksGrid extends ConsumerWidget {
  const _WeeksGrid({required this.offering});

  final OfferingContext offering;

  static const double _minCardWidth = 220;
  static const double _gap = 16;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offeringId = offering.offeringId;
    final summary = offering.summary;
    final materials = ref.watch(materialsViewModelProvider(offeringId)).value;
    final assignments = ref
        .watch(assignmentsViewModelProvider(offeringId))
        .value;
    final today = DateOnly.fromLocal(ref.watch(clockProvider)());

    int? countIn<T>(List<T>? items, int? Function(T) weekOf, int? week) =>
        items == null
        ? null
        : itemsInWeek(items, weekOf, week, weekCount: summary.weekCount).length;

    final generalCount =
        (countIn(materials, (m) => m.weekNumber, null) ?? 0) +
        (countIn(assignments, (a) => a.weekNumber, null) ?? 0);
    final slots = <_Slot>[
      ..._weekSlots(summary),
      // General only when something is in it, or for staff (they can add to it).
      if (generalCount > 0 || offering.isStaff)
        (week: null, start: null, end: null),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = ((width + _gap) / (_minCardWidth + _gap)).floor().clamp(
          1,
          5,
        );
        final cardWidth = (width - _gap * (columns - 1)) / columns;
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final slot in slots)
              SizedBox(
                width: cardWidth,
                child: WeekCard(
                  key: ValueKey('week-card-${slot.week ?? 'general'}'),
                  week: slot.week,
                  startDate: slot.start,
                  endDate: slot.end,
                  materialCount: countIn(
                    materials,
                    (m) => m.weekNumber,
                    slot.week,
                  ),
                  assignmentCount: countIn(
                    assignments,
                    (a) => a.weekNumber,
                    slot.week,
                  ),
                  isCurrent: _contains(slot, today),
                  onTap: () =>
                      context.go(Routes.offeringWeek(offeringId, slot.week)),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Weeks 1 to the week count, with dates when the server sent them.
  static List<_Slot> _weekSlots(OfferingSummary summary) {
    final byNumber = {for (final w in summary.weeks) w.number: w};
    return [
      for (var n = 1; n <= summary.weekCount; n++)
        (week: n, start: byNumber[n]?.startDate, end: byNumber[n]?.endDate),
    ];
  }

  static bool _contains(_Slot slot, DateTime day) {
    final start = slot.start;
    final end = slot.end;
    return start != null &&
        end != null &&
        !day.isBefore(start) &&
        !day.isAfter(end);
  }
}
