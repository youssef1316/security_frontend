import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../../announcements/presentation/widgets/latest_announcements_panel.dart';
import '../../../assignments/assignments_strings.dart';
import '../../courses_strings.dart';
import '../../domain/entities/offering_summary.dart';
import '../viewmodels/teaching_offerings_view_model.dart';

/// `/staff/offerings`: the TA and Lecturer landing page. The newest global
/// announcements, then the offerings the user teaches, with their role.
class TeachingOfferingsPage extends ConsumerWidget {
  const TeachingOfferingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offerings = ref.watch(teachingOfferingsViewModelProvider);
    final theme = Theme.of(context);
    return RoleScaffold(
      title: CoursesStrings.teachingTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LatestAnnouncementsPanel(),
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text(
              CoursesStrings.teachingTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 8),
          AsyncValueView<Paged<OfferingSummary>>(
            value: offerings,
            onRetry: () => ref.invalidate(teachingOfferingsViewModelProvider),
            data: (page) => PagedTable<OfferingSummary>(
              emptyText: CoursesStrings.noTeaching,
              page: page,
              onPageChanged: (p) => ref
                  .read(teachingOfferingsViewModelProvider.notifier)
                  .goToPage(p),
              onRowTap: (o) => context.go(Routes.offeringWeeks(o.offeringId)),
              columns: [
                PagedColumn('Code', (o) => Text(o.courseCode)),
                PagedColumn(
                  'Title',
                  (o) => ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Text(o.courseTitle),
                  ),
                ),
                PagedColumn('Year', (o) => Text(o.academicYear)),
                PagedColumn('Term', (o) => Text(o.term)),
                PagedColumn(
                  'Dates',
                  (o) => Text(
                    '${DateOnly.display(o.startDate)} to '
                    '${DateOnly.display(o.endDate)}',
                  ),
                ),
                PagedColumn(
                  CoursesStrings.passingGradeLabel,
                  (o) => Text(
                    CoursesStrings.passingGradeValue(
                      formatMark(o.passingGrade),
                    ),
                  ),
                  numeric: true,
                ),
                const PagedColumn(CoursesStrings.roleColumn, _roleChips),
              ],
              rowActions: (o) => [
                TextButton(
                  onPressed: () =>
                      context.go(Routes.offeringWeeks(o.offeringId)),
                  child: const Text(CoursesStrings.open),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One chip per known role (`TA`, `Lecturer`). An unknown role name from the
/// server is ignored, never guessed (FD7).
Widget _roleChips(OfferingSummary o) {
  final roles = [for (final name in o.roles) ?Role.fromApi(name)];
  return Wrap(
    spacing: 4,
    runSpacing: 4,
    children: [
      for (final role in roles) StatusChip(role.apiName, tone: StatusTone.info),
    ],
  );
}
