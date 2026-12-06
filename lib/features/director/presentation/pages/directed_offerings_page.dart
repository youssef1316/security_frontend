import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/utils/date_format.dart';
import '../../../announcements/presentation/widgets/latest_announcements_panel.dart';
import '../../../assignments/assignments_strings.dart';
import '../../../courses/courses_strings.dart';
import '../../../courses/domain/entities/offering_summary.dart';
import '../../director_strings.dart';
import '../viewmodels/directed_offerings_view_model.dart';
import '../widgets/passing_grade_dialog.dart';

/// `/director/offerings`: the Course Director landing page. The newest global
/// announcements, a "Create course" button, then the offerings the director
/// directs, each with Staff, Assignments and New offering.
class DirectedOfferingsPage extends ConsumerWidget {
  const DirectedOfferingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offerings = ref.watch(directedOfferingsViewModelProvider);
    final theme = Theme.of(context);
    return RoleScaffold(
      title: DirectorStrings.directedTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LatestAnnouncementsPanel(),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(
                  DirectorStrings.directedTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              FilledButton.icon(
                onPressed: () => context.go(Routes.newCourse),
                icon: const Icon(Icons.add),
                label: const Text(DirectorStrings.createCourse),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AsyncValueView<Paged<OfferingSummary>>(
            value: offerings,
            onRetry: () => ref.invalidate(directedOfferingsViewModelProvider),
            data: (page) => PagedTable<OfferingSummary>(
              emptyText: DirectorStrings.noDirected,
              page: page,
              onPageChanged: (p) => ref
                  .read(directedOfferingsViewModelProvider.notifier)
                  .goToPage(p),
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
                  DirectorStrings.editPassingGrade,
                  (o) => Text(
                    CoursesStrings.passingGradeValue(
                      formatMark(o.passingGrade),
                    ),
                  ),
                  numeric: true,
                ),
              ],
              rowActions: (o) => [
                TextButton(
                  onPressed: () =>
                      context.go(Routes.offeringStaff(o.offeringId)),
                  child: const Text(DirectorStrings.staff),
                ),
                TextButton(
                  onPressed: () =>
                      context.go(Routes.directorAssignments(o.offeringId)),
                  child: const Text(DirectorStrings.assignments),
                ),
                TextButton(
                  onPressed: () => unawaited(
                    showPassingGradeDialog(
                      context,
                      offeringId: o.offeringId,
                      current: o.passingGrade,
                    ),
                  ),
                  child: const Text(DirectorStrings.editPassingGrade),
                ),
                TextButton(
                  onPressed: () => context.go(Routes.newOffering(o.courseId)),
                  child: const Text(DirectorStrings.newOffering),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
