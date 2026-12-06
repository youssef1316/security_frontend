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
import '../../../assignments/assignments_strings.dart';
import '../../courses_strings.dart';
import '../../domain/entities/offering_summary.dart';
import '../viewmodels/offering_summary_provider.dart';
import 'offering_not_found_view.dart';
import 'offering_weeks_panel.dart';

/// Which kind of user looks at an offering. A Course Director is never staff
/// or a student on the same offering (D44), so exactly one value applies.
enum OfferingViewer {
  /// Anyone who is neither staff nor the Course Director (a student).
  student,

  /// A TA or Lecturer of the offering.
  staff,

  /// The Course Director of the offering.
  director,
}

/// The sections of an offering. Student, TA and Lecturer have [weeks] (the
/// week cards, each holding that week's materials and assignments) and
/// [announcements]. A Course Director has
/// [directorAssignments] (the D98 list, for grading) and [directorStaff], and
/// never the other two (the server answers `403` for them). [gradebook] is
/// read by staff and the Course Director, never by a student.
///
/// The declaration order is the tab order: staff see Weeks, Announcements,
/// Gradebook; the Course Director sees Assignments, Staff, Gradebook.
enum OfferingTab {
  weeks(CoursesStrings.weeksTab, {
    OfferingViewer.student,
    OfferingViewer.staff,
  }),
  announcements(CoursesStrings.announcementsTab, {
    OfferingViewer.student,
    OfferingViewer.staff,
  }),
  directorAssignments(CoursesStrings.assignmentsTab, {OfferingViewer.director}),
  directorStaff(CoursesStrings.staffTab, {OfferingViewer.director}),
  gradebook(CoursesStrings.gradebookTab, {
    OfferingViewer.staff,
    OfferingViewer.director,
  });

  const OfferingTab(this.label, this.viewers);

  final String label;

  /// The kinds of user that get this tab.
  final Set<OfferingViewer> viewers;

  /// Whether [viewer] gets this tab.
  bool visibleTo(OfferingViewer viewer) => viewers.contains(viewer);

  /// A tab that only the Course Director of the offering gets.
  bool get directorOnly =>
      viewers.length == 1 && viewers.contains(OfferingViewer.director);

  /// The tabs one kind of user sees, in order.
  static List<OfferingTab> forViewer(OfferingViewer viewer) => [
    for (final t in values)
      if (t.visibleTo(viewer)) t,
  ];

  String location(String offeringId) => switch (this) {
    OfferingTab.weeks => Routes.offeringWeeks(offeringId),
    OfferingTab.announcements => Routes.offeringAnnouncements(offeringId),
    OfferingTab.directorAssignments => Routes.directorAssignments(offeringId),
    OfferingTab.directorStaff => Routes.offeringStaff(offeringId),
    OfferingTab.gradebook => Routes.offeringGradebook(offeringId),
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
/// a tab bar that moves between the routes of the role (two for students,
/// three for staff and for the Course Director), and the page content. Staff actions
/// (F6) are passed as [actionsBuilder] by the pages. A page whose tab does not
/// belong to the role (a Course Director on Weeks, a student on a director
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
    final viewer = director
        ? OfferingViewer.director
        : (staff ? OfferingViewer.staff : OfferingViewer.student);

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
                if (!tab.visibleTo(viewer)) {
                  return _NotForRole(
                    summary: data,
                    director: director,
                    message: tab.directorOnly
                        ? CoursesStrings.directorOnlyPage
                        : CoursesStrings.staffAndDirectorOnlyPage,
                  );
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
                      tabs: OfferingTab.forViewer(viewer),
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
            Text(
              '${CoursesStrings.passingGradeLabel}: '
              '${CoursesStrings.passingGradeValue(formatMark(summary.passingGrade))}',
              style: theme.textTheme.bodyMedium,
            ),
            // Students only: Active or Completed.
            if (summary.enrolmentStatus != null)
              StatusChip(
                enrolmentStatusLabel(summary),
                tone: summary.isCompleted
                    ? StatusTone.success
                    : StatusTone.neutral,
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
  const _NotForRole({
    required this.summary,
    required this.director,
    required this.message,
  });

  final OfferingSummary summary;
  final bool director;

  /// What a user who is not the Course Director is told.
  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Header(summary: summary),
        const SizedBox(height: 16),
        Text(director ? CoursesStrings.directorNoContent : message),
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
