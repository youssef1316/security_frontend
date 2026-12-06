import 'package:flutter/foundation.dart';

import '../../../../core/auth/role.dart';

/// A role held on one offering (a `course` scoped role, FD7).
@immutable
class OfferingRole {
  const OfferingRole(this.offeringId, this.role);

  final String offeringId;
  final Role role;

  @override
  bool operator ==(Object other) =>
      other is OfferingRole &&
      other.offeringId == offeringId &&
      other.role == role;

  @override
  int get hashCode => Object.hash(offeringId, role);
}

/// The signed-in user, as `GET /api/me` describes them. For UI routing only:
/// the server checks every request again.
@immutable
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    this.globalRoles = const {},
    this.offeringRoles = const [],
    this.mustChangePassword = false,
    this.departmentId,
    this.departmentName,
  });

  final String id;
  final String email;
  final String fullName;
  final Set<Role> globalRoles;
  final List<OfferingRole> offeringRoles;
  final bool mustChangePassword;

  /// The user's own department (`GET /api/me`), or null when there is none.
  /// The Course Director's new courses belong to it. The name is server text:
  /// only ever shown with `Text`.
  final String? departmentId;
  final String? departmentName;

  /// Whether the user holds [role] globally.
  bool has(Role role) => globalRoles.contains(role);

  /// Every role the user holds, global or on an offering.
  Set<Role> get allRoles => {
    ...globalRoles,
    for (final r in offeringRoles) r.role,
  };

  /// The API names of [allRoles] (global union course roles).
  Set<String> get allRoleNames => {for (final r in allRoles) r.apiName};

  /// The roles held on one offering.
  Set<Role> rolesIn(String offeringId) => {
    for (final r in offeringRoles)
      if (r.offeringId == offeringId) r.role,
  };

  @override
  bool operator ==(Object other) =>
      other is AppUser &&
      other.id == id &&
      other.email == email &&
      other.fullName == fullName &&
      other.mustChangePassword == mustChangePassword &&
      other.departmentId == departmentId &&
      other.departmentName == departmentName &&
      setEquals(other.globalRoles, globalRoles) &&
      listEquals(other.offeringRoles, offeringRoles);

  @override
  int get hashCode => Object.hash(
    id,
    email,
    fullName,
    mustChangePassword,
    departmentId,
    departmentName,
    Object.hashAllUnordered(globalRoles),
    Object.hashAll(offeringRoles),
  );

  // Never print the user's details.
  @override
  String toString() => 'AppUser(<hidden>)';
}
