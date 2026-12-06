import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/auth/domain/entities/app_user.dart';
import '../auth/role.dart';
import '../auth/session_controller.dart';
import '../auth/session_state.dart';
import '../ui/widgets/app_scaffold.dart';
import 'role_guard.dart';
import 'routes.dart';

part 'nav_items.g.dart';

/// The roles the user can switch between: one entry per landing page, in the
/// landing priority. TA and Lecturer share the teaching page, so only one of
/// them is listed.
List<Role> switchableRoles(AppUser user) {
  final roles = user.allRoles;
  return [
    if (roles.contains(Role.systemAdmin)) Role.systemAdmin,
    if (roles.contains(Role.studentsAdmin)) Role.studentsAdmin,
    if (roles.contains(Role.courseDirector)) Role.courseDirector,
    if (roles.contains(Role.lecturer))
      Role.lecturer
    else if (roles.contains(Role.ta))
      Role.ta,
    if (roles.contains(Role.student)) Role.student,
  ];
}

/// Which role the menu is for. Memory only: after a restart it is the landing
/// role again. Switching changes the menu and the landing page, never any
/// permission (APP_FLOW section 7.2).
@Riverpod(keepAlive: true)
class ActiveRole extends _$ActiveRole {
  @override
  Role? build() {
    // Rebuild (back to the default) only when a different user signs in.
    ref.watch(
      sessionControllerProvider.select(
        (s) => s is SessionSignedIn ? s.user.id : null,
      ),
    );
    final session = ref.read(sessionControllerProvider);
    return session is SessionSignedIn ? landingRoleFor(session.user) : null;
  }

  /// Ignored when the user does not hold the role.
  void select(Role role) {
    final session = ref.read(sessionControllerProvider);
    if (session is! SessionSignedIn) return;
    if (!switchableRoles(session.user).contains(role)) return;
    state = role;
  }
}

/// Whether the side menu (the rail, from 840 wide) is shown. Memory only and
/// shared by every page, so it stays as set while the user navigates.
@Riverpod(keepAlive: true)
class NavRailVisible extends _$NavRailVisible {
  @override
  bool build() => true;

  void toggle() => state = !state;
}

/// The menu for [user], for the [active] role (default: the landing role).
/// Student, TA, Lecturer, Course Director, Students Admin and System Admin
/// lists follow APP_FLOW section 7.1. Students Admin and System Admin have no
/// link to course content, submissions or grades.
List<AppNavItem> navItemsFor(AppUser user, Role? active) {
  final role = active != null && switchableRoles(user).contains(active)
      ? active
      : landingRoleFor(user);
  final main = switch (role) {
    Role.student => const [
      AppNavItem(
        label: 'My courses',
        icon: Icons.menu_book_outlined,
        location: Routes.myCourses,
      ),
      AppNavItem(
        label: 'My submissions',
        icon: Icons.upload_file_outlined,
        location: Routes.mySubmissions,
      ),
      AppNavItem(
        label: 'My grades',
        icon: Icons.grade_outlined,
        location: Routes.myGrades,
      ),
    ],
    Role.ta || Role.lecturer => const [
      AppNavItem(
        label: 'Teaching offerings',
        icon: Icons.school_outlined,
        location: Routes.teaching,
      ),
    ],
    Role.courseDirector => const [
      AppNavItem(
        label: 'Directed offerings',
        icon: Icons.account_tree_outlined,
        location: Routes.director,
      ),
      AppNavItem(
        label: 'Create course',
        icon: Icons.add_box_outlined,
        location: Routes.newCourse,
      ),
    ],
    Role.studentsAdmin => const [
      AppNavItem(
        label: 'Offerings (enrolments)',
        icon: Icons.how_to_reg_outlined,
        location: Routes.enrolments,
      ),
      AppNavItem(
        label: 'Student accounts',
        icon: Icons.group_add_outlined,
        location: Routes.studentAccounts,
      ),
    ],
    Role.systemAdmin => const [
      AppNavItem(
        label: 'Users',
        icon: Icons.people_outline,
        location: Routes.users,
      ),
      AppNavItem(
        label: 'Global announcements',
        icon: Icons.campaign_outlined,
        location: Routes.adminAnnouncements,
      ),
      AppNavItem(
        label: 'Incidents',
        icon: Icons.warning_amber_outlined,
        location: Routes.incidents,
      ),
      AppNavItem(
        label: 'Login attempts',
        icon: Icons.login_outlined,
        location: Routes.loginAttempts,
      ),
      AppNavItem(
        label: 'Audit log',
        icon: Icons.fact_check_outlined,
        location: Routes.auditLogs,
      ),
      AppNavItem(
        label: 'Access report',
        icon: Icons.assessment_outlined,
        location: Routes.accessReport,
      ),
    ],
    null => const <AppNavItem>[],
  };
  return [
    ...main,
    const AppNavItem(
      label: 'Announcements',
      icon: Icons.notifications_none,
      location: Routes.announcements,
    ),
    const AppNavItem(
      label: 'Account',
      icon: Icons.account_circle_outlined,
      location: Routes.account,
    ),
    const AppNavItem(
      label: 'Security guidance',
      icon: Icons.shield_outlined,
      location: Routes.guidance,
    ),
  ];
}
