import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_strings.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../auth/role.dart';
import '../auth/session_controller.dart';
import '../auth/session_state.dart';
import '../ui/widgets/app_scaffold.dart';
import '../ui/widgets/rail_identity.dart';
import 'nav_items.dart';
import 'role_guard.dart';
import 'routes.dart';

/// `AppScaffold` with the menu of the active role and the user menu, so no
/// page repeats that code.
///
/// - Signed out: no menu (for example the public guidance page).
/// - Password change required: no menu, only "Sign out" (the guard allows
///   only `/change-password` and `/security-guidance` anyway).
class RoleScaffold extends ConsumerWidget {
  const RoleScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.floatingActionButton,
  });

  final String title;
  final Widget body;

  /// Shown before the user menu.
  final List<Widget> actions;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    if (session is! SessionSignedIn) {
      return AppScaffold(
        title: title,
        body: body,
        actions: actions,
        floatingActionButton: floatingActionButton,
      );
    }
    final user = session.user;
    if (user.mustChangePassword) {
      return AppScaffold(
        title: title,
        body: body,
        floatingActionButton: floatingActionButton,
        actions: [
          ...actions,
          TextButton(
            onPressed: () =>
                ref.read(sessionControllerProvider.notifier).logout(),
            child: const Text(AuthStrings.signOut),
          ),
        ],
      );
    }
    final active = ref.watch(activeRoleProvider);
    final switchable = switchableRoles(user);
    final selected = active != null && switchable.contains(active)
        ? active
        : landingRoleFor(user);
    final router = GoRouter.maybeOf(context);
    // The router's current location. (GoRouterState.of throws for a page that
    // is leaving, while a transition runs.)
    final location = router?.routeInformationProvider.value.uri.path;

    void selectRole(Role role) {
      ref.read(activeRoleProvider.notifier).select(role);
      context.go(landingForRole(role));
    }

    return AppScaffold(
      title: title,
      body: body,
      destinations: navItemsFor(user, selected),
      currentLocation: location,
      onNavigate: (item) => context.go(item.location),
      railVisible: ref.watch(navRailVisibleProvider),
      onToggleRail: () => ref.read(navRailVisibleProvider.notifier).toggle(),
      floatingActionButton: floatingActionButton,
      railFooter: selected == null
          ? null
          : RailIdentity(name: user.fullName, role: selected.label),
      drawerHeader: _DrawerHeader(
        user: user,
        roles: switchable,
        selected: selected,
        onSelect: selectRole,
      ),
      actions: [
        ...actions,
        _UserMenu(
          user: user,
          roles: switchable,
          selected: selected,
          onSelectRole: selectRole,
          onSignOut: () =>
              ref.read(sessionControllerProvider.notifier).logout(),
        ),
      ],
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({
    required this.user,
    required this.roles,
    required this.selected,
    required this.onSelect,
  });

  final AppUser user;
  final List<Role> roles;
  final Role? selected;
  final ValueChanged<Role> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(user.fullName, style: Theme.of(context).textTheme.titleMedium),
        Text(user.email, style: Theme.of(context).textTheme.bodySmall),
        if (roles.length >= 2) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<Role>(
            initialValue: selected,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Menu for role',
              isDense: true,
            ),
            items: [
              for (final role in roles)
                DropdownMenuItem(value: role, child: Text(role.label)),
            ],
            onChanged: (role) {
              if (role == null) return;
              Navigator.of(context).pop();
              onSelect(role);
            },
          ),
        ],
      ],
    );
  }
}

enum _MenuAction { account, guidance, signOut }

class _UserMenu extends StatelessWidget {
  const _UserMenu({
    required this.user,
    required this.roles,
    required this.selected,
    required this.onSelectRole,
    required this.onSignOut,
  });

  final AppUser user;
  final List<Role> roles;
  final Role? selected;
  final ValueChanged<Role> onSelectRole;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<Object>(
      tooltip: 'Account menu',
      icon: const Icon(Icons.account_circle),
      onSelected: (value) {
        switch (value) {
          case _MenuAction.account:
            context.go(Routes.account);
          case _MenuAction.guidance:
            context.go(Routes.guidance);
          case _MenuAction.signOut:
            onSignOut();
          case Role():
            onSelectRole(value);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<Object>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.fullName,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(user.email, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        const PopupMenuDivider(),
        if (roles.length >= 2)
          for (final role in roles)
            CheckedPopupMenuItem<Object>(
              value: role,
              checked: role == selected,
              child: Text('Menu: ${role.label}'),
            ),
        if (roles.length >= 2) const PopupMenuDivider(),
        const PopupMenuItem<Object>(
          value: _MenuAction.account,
          child: Text('Account'),
        ),
        const PopupMenuItem<Object>(
          value: _MenuAction.guidance,
          child: Text('Security guidance'),
        ),
        const PopupMenuItem<Object>(
          value: _MenuAction.signOut,
          child: Text(AuthStrings.signOut),
        ),
      ],
    );
  }
}
