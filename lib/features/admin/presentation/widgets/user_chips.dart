import 'package:flutter/material.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../admin_strings.dart';
import '../../domain/entities/admin_user.dart';

/// The text of one role chip: "Lecturer", or "Lecturer · this course" for a
/// role held on one offering. The words are fixed; no server text is used.
String roleChipLabel(UserRole role) => role.global
    ? role.role.label
    : '${role.role.label} · ${AdminStrings.courseScope}';

/// The roles of a user as chips. The text is always visible. An empty list
/// shows a dash.
class RoleChips extends StatelessWidget {
  const RoleChips({super.key, required this.roles});

  final List<UserRole> roles;

  @override
  Widget build(BuildContext context) {
    if (roles.isEmpty) return const Text(AdminStrings.none);
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final role in roles)
          StatusChip(roleChipLabel(role), tone: StatusTone.info),
      ],
    );
  }
}

/// Active or Deactivated, and "Temporary password" and "Locked" when they
/// apply. The text is always visible, so colour is never the only signal.
class UserStatusChips extends StatelessWidget {
  const UserStatusChips({super.key, required this.user});

  final AdminUser user;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        user.isActive
            ? const StatusChip(AdminStrings.active, tone: StatusTone.success)
            : const StatusChip(
                AdminStrings.deactivated,
                tone: StatusTone.error,
              ),
        if (user.mustChangePassword)
          const StatusChip(
            AdminStrings.temporaryPassword,
            tone: StatusTone.warning,
          ),
        if (user.isLockedOut)
          const StatusChip(AdminStrings.locked, tone: StatusTone.error),
      ],
    );
  }
}
