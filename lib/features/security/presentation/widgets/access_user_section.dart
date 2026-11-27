import 'package:flutter/material.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../domain/entities/access_report.dart';
import '../../security_strings.dart';

/// The access report of one user. The header is the name and email. Every
/// value is server text, shown with `Text` and `SelectableText` only. There
/// are no grade values and no course content in this report.
class AccessUserSection extends StatelessWidget {
  const AccessUserSection({super.key, required this.report});

  final AccessUserReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(report.email, style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: 2),
            Text(report.fullName, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StatusChip(
                  report.isActive
                      ? SecurityStrings.active
                      : SecurityStrings.deactivated,
                  tone: report.isActive ? StatusTone.success : StatusTone.error,
                ),
                StatusChip(
                  '${SecurityStrings.accessDeniedLabel}: '
                  '${report.accessDeniedCount}',
                  tone: report.accessDeniedCount > 0
                      ? StatusTone.warning
                      : StatusTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: 4),
            SelectableText(report.userId, style: theme.textTheme.bodySmall),
            const _Heading(SecurityStrings.rolesTitle),
            if (report.roles.isEmpty)
              const Text(SecurityStrings.noRoles)
            else
              for (final role in report.roles) _RoleRow(role: role),
            const _Heading(SecurityStrings.sessionsTitle),
            Text(
              SecurityStrings.sessionsSummary(
                report.sessionsTotal,
                report.sessions.length,
              ),
            ),
            if (report.sessions.isEmpty)
              const Text(SecurityStrings.noSessions)
            else
              for (final session in report.sessions)
                _Line(_sessionText(session)),
            const _Heading(SecurityStrings.loginsTitle),
            Text(
              SecurityStrings.loginsSummary(
                report.loginsSucceeded,
                report.loginsFailed,
                report.logins.length,
              ),
            ),
            if (report.logins.isEmpty)
              const Text(SecurityStrings.noLogins)
            else
              for (final attempt in report.logins) _Line(_loginText(attempt)),
            const _Heading(SecurityStrings.actionsTitle),
            Text(
              SecurityStrings.actionsSummary(
                report.actionsTotal,
                report.actions.length,
              ),
            ),
            if (report.actions.isEmpty)
              const Text(SecurityStrings.noActions)
            else
              for (final action in report.actions) _Line(_actionText(action)),
          ],
        ),
      ),
    );
  }
}

String _orDash(String? value) =>
    value == null || value.isEmpty ? SecurityStrings.none : value;

String _sessionText(AccessSession s) {
  final ended = s.revokedAt == null
      ? ''
      : ' · ${SecurityStrings.ended} ${formatDateTime(s.revokedAt!)}';
  return '${formatDateTime(s.createdAt)} · last seen '
      '${formatDateTime(s.lastSeenAt)} · IP ${_orDash(s.ipAddress)}$ended';
}

String _loginText(AccessLoginAttempt a) {
  final result = a.succeeded
      ? SecurityStrings.success
      : '${SecurityStrings.failed} (${_orDash(a.failureReason)})';
  return '${formatDateTime(a.attemptedAt)} · $result · '
      'IP ${_orDash(a.ipAddress)}';
}

String _actionText(AccessAction a) {
  final entity = a.entityType == null && a.entityId == null
      ? SecurityStrings.none
      : '${_orDash(a.entityType)} ${_orDash(a.entityId)}';
  return '${formatDateTime(a.occurredAt)} · ${a.action} · $entity';
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 4),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}

class _RoleRow extends StatelessWidget {
  const _RoleRow({required this.role});

  final AccessRole role;

  @override
  Widget build(BuildContext context) {
    final known = Role.fromApi(role.role);
    final name = known?.label ?? SecurityStrings.unknownRole;
    final offering = role.offeringId == null
        ? SecurityStrings.globalScope
        : '${SecurityStrings.courseScope} ${_orDash(role.courseCode)}, '
              '${_orDash(role.academicYear)}, ${_orDash(role.term)}';
    final until = role.validUntil == null
        ? 'no end date'
        : formatDateTime(role.validUntil!);
    final lines = [
      offering,
      'Valid ${formatDateTime(role.validFrom)} to $until',
      'Assigned by ${_orDash(role.assignedByEmail)}',
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(name, style: Theme.of(context).textTheme.bodyLarge),
              if (role.isCurrent)
                const StatusChip(
                  SecurityStrings.current,
                  tone: StatusTone.info,
                ),
            ],
          ),
          for (final line in lines)
            Text(line, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
