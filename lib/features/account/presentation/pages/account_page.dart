import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/auth/session_controller.dart';
import '../../../../core/auth/session_state.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/confirm_dialog.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../account_strings.dart';
import '../../domain/entities/user_session.dart';
import '../viewmodels/my_sessions_view_model.dart';

/// `/account`: profile, change password link, my sessions.
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final user = session is SessionSignedIn ? session.user : null;
    return RoleScaffold(
      title: AccountStrings.title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (user != null) _Profile(user: user),
          const SizedBox(height: 24),
          const _SessionsSection(),
        ],
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final roles = Role.values.where(user.allRoles.contains);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AccountStrings.profile, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Text(user.fullName, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            SelectableText(user.email),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final role in roles)
                  StatusChip(role.label, tone: StatusTone.info),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => context.go(Routes.changePassword),
              icon: const Icon(Icons.password),
              label: const Text('Change password'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionsSection extends ConsumerWidget {
  const _SessionsSection();

  Future<void> _revoke(
    BuildContext context,
    WidgetRef ref,
    UserSession session,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: session.isCurrent
          ? AccountStrings.revokeCurrentTitle
          : AccountStrings.revokeTitle,
      message: session.isCurrent
          ? AccountStrings.revokeCurrentMessage
          : AccountStrings.revokeMessage,
      confirmLabel: session.isCurrent ? 'Sign out' : AccountStrings.revoke,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final message = await ref
        .read(mySessionsViewModelProvider.notifier)
        .revoke(session);
    if (message != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(mySessionsViewModelProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AccountStrings.sessions,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        AsyncValueView<List<UserSession>>(
          value: sessions,
          onRetry: () => ref.invalidate(mySessionsViewModelProvider),
          data: (list) => PagedTable<UserSession>(
            emptyText: AccountStrings.noSessions,
            page: Paged<UserSession>(
              items: list,
              page: 1,
              pageSize: list.isEmpty ? 1 : list.length,
              totalCount: list.length,
              totalPages: 1,
            ),
            onPageChanged: (_) {},
            columns: [
              PagedColumn(
                'Device',
                (s) => ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.userAgent ?? AccountStrings.unknown),
                      if (s.isCurrent) ...[
                        const SizedBox(height: 4),
                        const StatusChip(
                          AccountStrings.thisDevice,
                          tone: StatusTone.success,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              PagedColumn(
                'IP address',
                (s) => Text(s.ipAddress ?? AccountStrings.unknown),
              ),
              PagedColumn(
                'Signed in',
                (s) => Text(formatDateTime(s.createdAt)),
              ),
              PagedColumn(
                'Last seen',
                (s) => Text(formatDateTime(s.lastSeenAt)),
              ),
              PagedColumn('Expires', (s) => Text(formatDateTime(s.expiresAt))),
            ],
            rowActions: (s) => [
              TextButton(
                onPressed: () => _revoke(context, ref, s),
                child: const Text(AccountStrings.revoke),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
