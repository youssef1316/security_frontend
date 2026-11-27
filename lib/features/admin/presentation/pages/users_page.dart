import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../announcements/presentation/widgets/latest_announcements_panel.dart';
import '../../admin_strings.dart';
import '../../domain/entities/admin_user.dart';
import '../viewmodels/users_list_view_model.dart';
import '../viewmodels/users_search_view_model.dart';
import '../widgets/create_account_dialog.dart';
import '../widgets/user_chips.dart';

/// `/admin/users`: the System Admin landing page. The newest global
/// announcements, a debounced search, "Create account" and the paged users
/// (email, name, university ID, roles, status). A row opens the user page.
/// Nothing here shows course content or grade values.
class UsersPage extends ConsumerWidget {
  const UsersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(usersListViewModelProvider);
    final searchError = ref.watch(
      usersSearchViewModelProvider.select((s) => s.error),
    );
    final theme = Theme.of(context);
    return RoleScaffold(
      title: AdminStrings.usersTitle,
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
                  AdminStrings.usersTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              FilledButton.icon(
                onPressed: () => unawaited(showCreateAccountDialog(context)),
                icon: const Icon(Icons.person_add_alt),
                label: const Text(AdminStrings.createAccount),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.search,
            onChanged: ref.read(usersSearchViewModelProvider.notifier).setText,
            decoration: InputDecoration(
              labelText: AdminStrings.searchLabel,
              prefixIcon: const Icon(Icons.search),
              errorText: searchError,
            ),
          ),
          const SizedBox(height: 8),
          AsyncValueView<Paged<AdminUser>>(
            value: users,
            onRetry: () => ref.invalidate(usersListViewModelProvider),
            data: (page) => PagedTable<AdminUser>(
              emptyText: AdminStrings.noUsers,
              page: page,
              onPageChanged: (p) =>
                  ref.read(usersListViewModelProvider.notifier).goToPage(p),
              onRowTap: (u) => context.go(Routes.user(u.id)),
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
                  onPressed: () => context.go(Routes.user(u.id)),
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
