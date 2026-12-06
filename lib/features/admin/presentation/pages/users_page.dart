import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../announcements/presentation/widgets/latest_announcements_panel.dart';
import '../../admin_strings.dart';
import '../../domain/accounts_scope.dart';
import '../../domain/entities/admin_user.dart';
import '../accounts_scope_ui.dart';
import '../viewmodels/users_list_view_model.dart';
import '../viewmodels/users_search_view_model.dart';
import '../widgets/create_account_dialog.dart';
import '../widgets/user_chips.dart';

/// `/admin/users`: the System Admin landing page. With
/// [AccountsScope.students] the same page is `/students-admin/students/accounts`:
/// student accounts only, no announcements panel and no roles column. The newest global
/// announcements, a debounced search, "Create account" and the paged users
/// (email, name, university ID, roles, status). A row opens the user page.
/// Nothing here shows course content or grade values.
class UsersPage extends ConsumerWidget {
  const UsersPage({super.key, this.scope = AccountsScope.admin});

  /// Whose accounts the page lists: every account (System Admin) or the
  /// student accounts (Students Admin).
  final AccountsScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(usersListViewModelProvider(scope: scope));
    final searchError = ref.watch(
      usersSearchViewModelProvider(scope: scope).select((s) => s.error),
    );
    final theme = Theme.of(context);
    return RoleScaffold(
      title: scope.listTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (scope == AccountsScope.admin) ...[
            const LatestAnnouncementsPanel(),
            const SizedBox(height: 24),
          ],
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(
                  scope.listTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              FilledButton.icon(
                onPressed: () =>
                    unawaited(showCreateAccountDialog(context, scope: scope)),
                icon: const Icon(Icons.person_add_alt),
                label: Text(scope.createLabel),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.search,
            onChanged: ref
                .read(usersSearchViewModelProvider(scope: scope).notifier)
                .setText,
            decoration: InputDecoration(
              labelText: AdminStrings.searchLabel,
              prefixIcon: const Icon(Icons.search),
              errorText: searchError,
            ),
          ),
          const SizedBox(height: 8),
          AsyncValueView<Paged<AdminUser>>(
            value: users,
            onRetry: () =>
                ref.invalidate(usersListViewModelProvider(scope: scope)),
            data: (page) => PagedTable<AdminUser>(
              emptyText: scope.emptyText,
              page: page,
              onPageChanged: (p) => ref
                  .read(usersListViewModelProvider(scope: scope).notifier)
                  .goToPage(p),
              onRowTap: (u) => context.go(scope.detailRoute(u.id)),
              columns: [
                // Every value is server text: `Text` only.
                PagedColumn(
                  'Email',
                  (u) => ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Text(u.email),
                  ),
                ),
                PagedColumn(
                  'Name',
                  (u) => ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Text(u.fullName),
                  ),
                ),
                PagedColumn(
                  'University ID',
                  (u) => Text(u.universityId ?? AdminStrings.none),
                ),
                // Every student account has the Student role only.
                if (scope.canManageRoles)
                  PagedColumn(
                    'Roles',
                    (u) => ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: RoleChips(roles: u.roles),
                    ),
                  ),
                PagedColumn(
                  'Status',
                  (u) => ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: UserStatusChips(user: u),
                  ),
                ),
              ],
              rowActions: (u) => [
                TextButton.icon(
                  onPressed: () => context.go(scope.detailRoute(u.id)),
                  icon: const Icon(Icons.manage_accounts_outlined),
                  label: const Text(AdminStrings.manage),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
