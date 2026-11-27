import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/auth/session_controller.dart';
import '../../../../core/auth/session_state.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../courses_strings.dart';
import '../../domain/entities/offering_summary.dart';
import '../viewmodels/offering_summary_provider.dart';
import 'offering_not_found_view.dart';

/// The sections of an offering. Student, TA and Lecturer have [materials],
/// [assignments] and [announcements]. A Course Director has
/// [directorAssignments] (the D98 list, for grading) and [directorStaff], and
/// never the other three (the server answers `403` for them).
enum OfferingTab {
  materials(CoursesStrings.materialsTab),
  assignments(CoursesStrings.assignmentsTab),
  announcements(CoursesStrings.announcementsTab),
  directorAssignments(CoursesStrings.assignmentsTab, directorOnly: true),
  directorStaff(CoursesStrings.staffTab, directorOnly: true);

  const OfferingTab(this.label, {this.directorOnly = false});

  final String label;

  /// A tab that only the Course Director of the offering gets.
  final bool directorOnly;

  /// The tabs one kind of user sees, in order.
  static List<OfferingTab> forRole({required bool director}) => [
    for (final t in values)
      if (t.directorOnly == director) t,
  ];

  String location(String offeringId) => switch (this) {
    OfferingTab.materials => Routes.offeringMaterials(offeringId),
    OfferingTab.assignments => Routes.offeringAssignments(offeringId),
    OfferingTab.announcements => Routes.offeringAnnouncements(offeringId),
    OfferingTab.directorAssignments => Routes.directorAssignments(offeringId),
    OfferingTab.directorStaff => Routes.offeringStaff(offeringId),
  };
}

/// What an offering page knows: the header data and the roles of the user on
/// this offering. The roles only decide which buttons are shown; the server
/// checks every request again.
class OfferingContext {
  const OfferingContext({
    required this.offeringId,
    required this.summary,
    required this.roles,
    required this.isStudent,
    this.isDirector = false,
  });

  final String offeringId;
  final OfferingSummary summary;

  /// Roles held on this offering (`AppUser.rolesIn`): TA, Lecturer, ...
  final Set<Role> roles;

  /// A student of the offering (and not staff on it).
  final bool isStudent;

  /// The Course Director of this offering. A Course Director is never staff or
  /// a student here (D44). They edit published grades only, and never see
  /// materials, uploads, announcements or any Publish control.
  final bool isDirector;

  bool get isStaff => roles.contains(Role.ta) || roles.contains(Role.lecturer);

  /// A Lecturer of this offering. Only a Lecturer sees the Publish buttons.
  bool get isLecturer => roles.contains(Role.lecturer);

  /// A student whose enrolment is not completed can submit work.
  bool get canSubmit => isStudent && !summary.readOnly;
}

/// The frame of every offering page: a header (course code, title, year, term),
/// a tab bar that moves between the routes of the role (three for students and
/// staff, two for the Course Director), and the page content. Staff actions
/// (F6) are passed as [actionsBuilder] by the pages. A page whose tab does not
/// belong to the role (a Course Director on Materials, a student on a director
/// page) shows a fixed note instead of the content, and makes no request.
class OfferingShell extends ConsumerWidget {
  const OfferingShell({
    super.key,
    required this.offeringId,
    required this.tab,
    required this.builder,
    this.actionsBuilder,
  });

  final String offeringId;
  final OfferingTab tab;

  /// Builds the page content once the header data is known.
  final Widget Function(BuildContext context, OfferingContext offering) builder;

  /// An actions area above the content (for example staff buttons). Nothing is
  /// shown when it returns an empty list or is null.
  final List<Widget> Function(OfferingContext offering)? actionsBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(offeringSummaryProvider(offeringId));
    final session = ref.watch(sessionControllerProvider);
    final user = session is SessionSignedIn ? session.user : null;
    final roles = user?.rolesIn(offeringId) ?? const <Role>{};
    final staff = roles.contains(Role.ta) || roles.contains(Role.lecturer);
    final director = roles.contains(Role.courseDirector);

    return RoleScaffold(
      title: tab.label,
      body: summary.hasError && summary.error is NotFoundFailure
          ? const OfferingNotFoundView()
          : AsyncValueView<OfferingSummary>(
              value: summary,
              onRetry: () =>
                  ref.invalidate(offeringSummaryProvider(offeringId)),
              data: (data) {
                final offering = OfferingContext(
                  offeringId: offeringId,
                  summary: data,
                  roles: roles,
                  isStudent:
                      !staff && !director && (user?.has(Role.student) ?? false),
                  isDirector: director,
                );
                if (tab.directorOnly != director) {
                  return _NotForRole(summary: data, director: director);
                }
                final actions = actionsBuilder?.call(offering) ?? const [];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(summary: data),
                    const SizedBox(height: 8),
                    _Tabs(
                      offeringId: offeringId,
                      selected: tab,
                      tabs: OfferingTab.forRole(director: director),
                    ),
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(spacing: 8, runSpacing: 8, children: actions),
                    ],
                    const SizedBox(height: 16),
                    builder(context, offering),
                  ],
                );
              },
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.summary});

  final OfferingSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            '${summary.courseCode} · ${summary.courseTitle}',
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${summary.academicYear} · ${summary.term}',
              style: theme.textTheme.bodyMedium,
            ),
            if (summary.readOnly) const StatusChip(CoursesStrings.readOnly),
          ],
        ),
      ],
    );
  }
}

/// The page does not belong to the role: no tabs, no content, no request.
class _NotForRole extends StatelessWidget {
  const _NotForRole({required this.summary, required this.director});

  final OfferingSummary summary;
  final bool director;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Header(summary: summary),
        const SizedBox(height: 16),
        Text(
          director
              ? CoursesStrings.directorNoContent
              : CoursesStrings.directorOnlyPage,
        ),
        const SizedBox(height: 16),
        if (director)
          OutlinedButton(
            onPressed: () => context.go(Routes.director),
            child: const Text(CoursesStrings.backToDirected),
          ),
      ],
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.offeringId,
    required this.selected,
    required this.tabs,
  });

  final String offeringId;
  final OfferingTab selected;
  final List<OfferingTab> tabs;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: CoursesStrings.courseSections,
      container: true,
      child: DefaultTabController(
        length: tabs.length,
        initialIndex: tabs.indexOf(selected).clamp(0, tabs.length - 1),
        child: TabBar(
          // Tabs sit at the start and scroll on a narrow window, so no label
          // is cut off.
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [for (final t in tabs) Tab(text: t.label)],
          onTap: (index) {
            final target = tabs[index];
            if (target != selected) {
              context.go(target.location(offeringId));
            }
          },
        ),
      ),
    );
  }
}
