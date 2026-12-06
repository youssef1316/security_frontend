import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import '../viewmodels/my_courses_view_model.dart';
import '../widgets/offering_weeks_panel.dart';

/// `/student/courses`: the Student landing page. The newest global
/// announcements, then the student's offerings.
class MyCoursesPage extends ConsumerWidget {
  const MyCoursesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(myCoursesViewModelProvider);
    final theme = Theme.of(context);
    return RoleScaffold(
      title: CoursesStrings.myCoursesTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LatestAnnouncementsPanel(),
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text(
              CoursesStrings.myCoursesTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 8),
          AsyncValueView<Paged<OfferingSummary>>(
            value: courses,
            onRetry: () => ref.invalidate(myCoursesViewModelProvider),
            data: (page) => PagedTable<OfferingSummary>(
              emptyText: CoursesStrings.noCourses,
              page: page,
              onPageChanged: (p) =>
                  ref.read(myCoursesViewModelProvider.notifier).goToPage(p),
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
                PagedColumn(
                  CoursesStrings.enrolmentLabel,
                  (o) => Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      StatusChip(
                        enrolmentStatusLabel(o),
                        tone: o.isCompleted
                            ? StatusTone.success
                            : StatusTone.neutral,
                      ),
                      if (o.readOnly) const StatusChip(CoursesStrings.readOnly),
                    ],
                  ),
                ),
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
