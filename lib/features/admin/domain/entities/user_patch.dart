import 'package:flutter/foundation.dart';

/// A partial update of a user (`PATCH /api/admin/users/{id}`). A null field
/// is left out of the request. The server cannot clear a value, only replace
/// it.
@immutable
class UserPatch {
  const UserPatch({
    this.fullName,
    this.universityId,
    this.departmentId,
    this.isActive,
  });

  final String? fullName;
  final String? universityId;
  final String? departmentId;
  final bool? isActive;

  bool get isEmpty =>
      fullName == null &&
      universityId == null &&
      departmentId == null &&
      isActive == null;
}
