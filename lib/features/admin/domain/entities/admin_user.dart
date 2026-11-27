import 'package:flutter/foundation.dart';

import '../../../../core/auth/role.dart';
import '../admin_rules.dart';

/// One role a user holds right now: [global] for a global role, otherwise a
/// role on one offering (`course` scope).
@immutable
class UserRole {
  const UserRole({required this.role, required this.global});

  final Role role;
  final bool global;

  @override
  bool operator ==(Object other) =>
      other is UserRole && other.role == role && other.global == global;

  @override
  int get hashCode => Object.hash(role, global);
}

/// An account as the System Admin sees it. It has no academic data. Names and
/// ids are server text: only ever shown with `Text`.
@immutable
class AdminUser {
  const AdminUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.isActive,
    required this.mustChangePassword,
    required this.isLockedOut,
    required this.createdAt,
    this.universityId,
    this.departmentId,
    this.roles = const [],
  });

  final String id;
  final String email;
  final String fullName;
  final String? universityId;
  final String? departmentId;
  final bool isActive;

  /// The user still has a temporary password.
  final bool mustChangePassword;
  final bool isLockedOut;
  final DateTime createdAt;

  /// Roles valid now, one entry per role and scope kind (no duplicates).
  final List<UserRole> roles;

  /// Whether the user holds [role] globally.
  bool holdsGlobally(Role role) => roles.any((r) => r.global && r.role == role);

  /// The global roles this screen can assign or revoke.
  List<Role> get privilegedGlobalRoles => [
    for (final role in assignableRoles)
      if (holdsGlobally(role)) role,
  ];

  /// The assignable roles the user does not hold globally.
  List<Role> get assignableMissing => [
    for (final role in assignableRoles)
      if (!holdsGlobally(role)) role,
  ];

  /// Every role that cannot be changed here: Student, TA and Lecturer, and any
  /// role held on one offering.
  List<UserRole> get readOnlyRoles => [
    for (final r in roles)
      if (!(r.global && isAssignable(r.role))) r,
  ];

  @override
  bool operator ==(Object other) =>
      other is AdminUser &&
      other.id == id &&
      other.email == email &&
      other.fullName == fullName &&
      other.universityId == universityId &&
      other.departmentId == departmentId &&
      other.isActive == isActive &&
      other.mustChangePassword == mustChangePassword &&
      other.isLockedOut == isLockedOut &&
      other.createdAt == createdAt &&
      listEquals(other.roles, roles);

  @override
  int get hashCode => Object.hash(
    id,
    email,
    fullName,
    universityId,
    departmentId,
    isActive,
    mustChangePassword,
    isLockedOut,
    createdAt,
    Object.hashAll(roles),
  );

  @override
  String toString() => 'AdminUser(<hidden>)';
}
