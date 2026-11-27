import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../announcements/presentation/widgets/latest_announcements_panel.dart';
import '../../domain/entities/admin_offering.dart';
import '../../students_admin_strings.dart';
import '../viewmodels/admin_offerings_view_model.dart';

/// `/students-admin/offerings`: the Students Admin landing page. The newest
/// global announcements, then the offerings (course code, title, academic year
/// and term only), each with "Enrolments". There is no link to course content,
/// submissions or grades.
class StudentsAdminOfferingsPage extends ConsumerWidget {
  const StudentsAdminOfferingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offerings = ref.watch(adminOfferingsViewModelProvider);
    final theme = Theme.of(context);
    return RoleScaffold(
      title: StudentsAdminStrings.offeringsTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LatestAnnouncementsPanel(),
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text(
              StudentsAdminStrings.offeringsTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 8),
          AsyncValueView<Paged<AdminOffering>>(
            value: offerings,
            onRetry: () => ref.invalidate(adminOfferingsViewModelProvider),
            data: (page) => PagedTable<AdminOffering>(
              emptyText: StudentsAdminStrings.noOfferings,
              page: page,
              onPageChanged: (p) => ref
                  .read(adminOfferingsViewModelProvider.notifier)
                  .goToPage(p),
              onRowTap: (o) => context.go(Routes.offeringEnrolments(o.id)),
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
              ],
              rowActions: (o) => [
                TextButton.icon(
                  onPressed: () => context.go(Routes.offeringEnrolments(o.id)),
                  icon: const Icon(Icons.how_to_reg_outlined),
                  label: const Text(StudentsAdminStrings.enrolments),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
