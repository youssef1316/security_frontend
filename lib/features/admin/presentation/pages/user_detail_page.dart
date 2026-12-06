import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/auth/session_controller.dart';
import '../../../../core/auth/session_state.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/confirm_dialog.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/one_time_secret_dialog.dart';
import '../../../../core/utils/date_format.dart';
import '../../../security/security_links.dart';
import '../../admin_strings.dart';
import '../../domain/accounts_scope.dart';
import '../../domain/entities/admin_user.dart';
import '../accounts_scope_ui.dart';
import '../viewmodels/user_account_view_model.dart';
import '../viewmodels/user_detail_view_model.dart';
import '../widgets/assign_course_director_dialog.dart';
import '../widgets/user_chips.dart';
import '../widgets/user_profile_section.dart';

/// `/admin/users/:id`: profile, account status and privileged roles of one
/// user. The user is found in the users list (there is no "get one user"
/// route). The page shows no course content and no grade values.
class UserDetailPage extends ConsumerWidget {
  const UserDetailPage({
    super.key,
    required this.userId,
    this.scope = AccountsScope.admin,
  });

  final String userId;

  /// The System Admin sees every account, roles and the access report; the
  /// Students Admin sees a student account without roles and without the
  /// access report.
  final AccountsScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userDetailViewModelProvider(userId, scope: scope);
    final user = ref.watch(provider);
    return RoleScaffold(
      title: scope.detailTitle,
      body: user.hasError && user.error is NotFoundFailure
          ? _UserNotFound(scope: scope)
          : AsyncValueView<AdminUser>(
              value: user,
              onRetry: () => ref.invalidate(provider),
              data: (data) => _Content(user: data, scope: scope),
            ),
    );
  }
}

class _UserNotFound extends StatelessWidget {
  const _UserNotFound({required this.scope});

  final AccountsScope scope;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ErrorText(notFoundMessage),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => context.go(scope.listRoute),
              child: Text(scope.backLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content({required this.user, required this.scope});

  final AdminUser user;
  final AccountsScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final account = userAccountViewModelProvider(user.id, scope: scope);
    final error = ref.watch(account.select((s) => s.errorMessage));
    ref.listen(account.select((s) => s.finished), (previous, next) {
      final notice = ref.read(account).notice;
      if (notice == null) return;
      final view = View.of(context);
      final direction = Directionality.of(context);
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(notice)));
      unawaited(SemanticsService.sendAnnouncement(view, notice, direction));
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.go(scope.listRoute),
            icon: const Icon(Icons.arrow_back),
            label: Text(scope.backLabel),
          ),
        ),
        Semantics(
          header: true,
          // Server text: `Text` only.
          child: Text(user.fullName, style: theme.textTheme.headlineSmall),
        ),
        const SizedBox(height: 4),
        Text(user.email, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text(
          '${AdminStrings.createdLabel}: ${formatDate(user.createdAt)}',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        UserStatusChips(user: user),
        if (scope.hasAccessReport)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => context.go(accessReportLinkFor(user.id)),
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text(AdminStrings.viewAccessReport),
            ),
          ),
        if (error != null) ...[const SizedBox(height: 12), ErrorText(error)],
        const SizedBox(height: 16),
        _Section(
          title: AdminStrings.profileTitle,
          child: UserProfileSection(
            key: ValueKey(
              'profile|${user.fullName}|${user.universityId}|${user.departmentId}',
            ),
            user: user,
            scope: scope,
          ),
        ),
        const SizedBox(height: 16),
        _StatusSection(user: user, scope: scope),
        if (scope.canManageRoles) ...[
          const SizedBox(height: 16),
          _RolesSection(user: user, scope: scope),
        ],
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

bool _isSelf(WidgetRef ref, AdminUser user) {
  final session = ref.watch(sessionControllerProvider);
  return session is SessionSignedIn &&
      session.user.id.toLowerCase() == user.id.toLowerCase();
}

class _StatusSection extends ConsumerWidget {
  const _StatusSection({required this.user, required this.scope});

  final AdminUser user;
  final AccountsScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = userAccountViewModelProvider(user.id, scope: scope);
    final busy = ref.watch(account.select((s) => s.busy));
    final self = _isSelf(ref, user);
    return _Section(
      title: AdminStrings.statusTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              if (user.isActive)
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _toggleActive(context, ref),
                  icon: const Icon(Icons.person_off_outlined),
                  label: const Text(AdminStrings.deactivate),
                )
              else
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _toggleActive(context, ref),
                  icon: const Icon(Icons.person_outline),
                  label: const Text(AdminStrings.activate),
                ),
              // Hidden for your own account (the server says 409 too).
              if (!self)
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _reset(context, ref),
                  icon: const Icon(Icons.password),
                  label: const Text(AdminStrings.resetPassword),
                ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => _forceLogout(context, ref),
                icon: const Icon(Icons.logout),
                label: const Text(AdminStrings.forceLogout),
              ),
              // Hidden for your own account (the server says 409 too).
              if (scope.canDeleteAccounts && !self)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: busy ? null : () => _delete(context, ref),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text(AdminStrings.deleteAccount),
                ),
            ],
          ),
          if (self) ...[
            const SizedBox(height: 8),
            Text(
              AdminStrings.selfResetNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _toggleActive(BuildContext context, WidgetRef ref) async {
    final deactivating = user.isActive;
    final confirmed = await showConfirmDialog(
      context,
      title: deactivating
          ? AdminStrings.deactivateTitle
          : AdminStrings.activateTitle,
      message: deactivating
          ? AdminStrings.deactivateMessage(user.fullName)
          : AdminStrings.activateMessage,
      confirmLabel: deactivating
          ? AdminStrings.deactivate
          : AdminStrings.activate,
      destructive: deactivating,
    );
    if (!confirmed || !context.mounted) return;
    await ref
        .read(userAccountViewModelProvider(user.id, scope: scope).notifier)
        .setActive(!deactivating);
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: AdminStrings.resetTitle,
      message: AdminStrings.resetMessage,
      confirmLabel: AdminStrings.resetConfirm,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    // The password is only the result of this call. It goes straight into the
    // one-time dialog and is not kept anywhere.
    final issued = await ref
        .read(userAccountViewModelProvider(user.id, scope: scope).notifier)
        .resetPassword();
    if (issued == null || !context.mounted) return;
    await showOneTimeSecretDialog(
      context,
      title: AdminStrings.temporaryPasswordTitle,
      secret: issued.value,
      explanation: AdminStrings.temporaryPasswordExplanation,
      expiresAt: issued.expiresAt,
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: AdminStrings.deleteTitle,
      message: AdminStrings.deleteMessage(user.fullName),
      confirmLabel: AdminStrings.deleteConfirm,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final deleted = await ref
        .read(userAccountViewModelProvider(user.id, scope: scope).notifier)
        .deleteAccount();
    // The user is gone: back to the list (it loads again).
    if (deleted && context.mounted) context.go(scope.listRoute);
  }

  Future<void> _forceLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: AdminStrings.forceLogoutTitle,
      message: AdminStrings.forceLogoutMessage,
      confirmLabel: AdminStrings.forceLogoutConfirm,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref
        .read(userAccountViewModelProvider(user.id, scope: scope).notifier)
        .forceLogout();
  }
}

class _RolesSection extends ConsumerWidget {
  const _RolesSection({required this.user, required this.scope});

  final AdminUser user;
  final AccountsScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final busy = ref.watch(
      userAccountViewModelProvider(user.id, scope: scope).select((s) => s.busy),
    );
    final held = user.privilegedGlobalRoles;
    final missing = user.assignableMissing;
    final other = user.readOnlyRoles;
    return _Section(
      title: AdminStrings.rolesTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (held.isEmpty)
            const Text(AdminStrings.noPrivilegedRoles)
          else
            for (final role in held)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(role.label, style: theme.textTheme.bodyLarge),
                    TextButton.icon(
                      onPressed: busy
                          ? null
                          : () => _revoke(context, ref, role),
                      icon: const Icon(Icons.remove_circle_outline),
                      label: Text('${AdminStrings.remove} ${role.label}'),
                    ),
                  ],
                ),
              ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(AdminStrings.assignRole, style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final role in missing)
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => _assign(context, ref, role),
                    icon: const Icon(Icons.add),
                    label: Text('${AdminStrings.assign} ${role.label}'),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Text(AdminStrings.otherRoles, style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          if (other.isEmpty)
            const Text(AdminStrings.noOtherRoles)
          else
            RoleChips(roles: other),
          const SizedBox(height: 8),
          Text(AdminStrings.rolesNote, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }

  Future<void> _assign(BuildContext context, WidgetRef ref, Role role) async {
    if (role == Role.courseDirector) {
      // A department is required: the dialog asks for it and sends it.
      await showAssignCourseDirectorDialog(context, user: user, scope: scope);
      return;
    }
    final confirmed = await showConfirmDialog(
      context,
      title: AdminStrings.assignTitle,
      message: AdminStrings.assignMessage(user.fullName, role.label),
      confirmLabel: AdminStrings.assign,
    );
    if (!confirmed || !context.mounted) return;
    await ref
        .read(userAccountViewModelProvider(user.id, scope: scope).notifier)
        .assignRole(role);
  }

  Future<void> _revoke(BuildContext context, WidgetRef ref, Role role) async {
    final confirmed = await showConfirmDialog(
      context,
      title: AdminStrings.removeTitle,
      message: role == Role.lecturer
          ? AdminStrings.removeLecturerMessage(user.fullName)
          : AdminStrings.removeRoleMessage(user.fullName, role.label),
      confirmLabel: AdminStrings.remove,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref
        .read(userAccountViewModelProvider(user.id, scope: scope).notifier)
        .revokeRole(role);
  }
}
