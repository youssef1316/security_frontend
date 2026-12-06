import '../../../../core/auth/role.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/admin_user.dart';
import '../entities/issued_password.dart';
import '../entities/new_account_input.dart';
import '../entities/user_patch.dart';

abstract interface class AdminRepository {
  /// `GET /api/admin/users?q=&page=&pageSize=`.
  Future<Result<Paged<AdminUser>>> listUsers({
    String? query,
    int? page,
    int? pageSize,
  });

  /// `POST /api/admin/users`: `201` with the user and a temporary password. A
  /// CourseDirector needs a department and takes over its active offerings.
  Future<Result<CreatedAccount>> createUser(NewAccountInput input);

  /// `PATCH /api/admin/users/{id}`: `200`.
  Future<Result<void>> updateUser(String userId, UserPatch patch);

  /// `POST /api/admin/users/{id}/roles` with `{role}`; a CourseDirector also
  /// needs [departmentId] (`{role, departmentId}`). The other roles must not
  /// have one.
  Future<Result<void>> assignRole(
    String userId,
    Role role, {
    String? departmentId,
  });

  /// `DELETE /api/admin/users/{id}/roles/{role}`: `204`.
  Future<Result<void>> revokeRole(String userId, Role role);

  /// `DELETE /api/admin/users/{id}`: `204`. A soft delete: the email and the
  /// university id can never be used again.
  Future<Result<void>> deleteUser(String userId);

  /// `POST /api/admin/users/{id}/temporary-password`: `200` with the new
  /// password.
  Future<Result<IssuedPassword>> resetTemporaryPassword(String userId);

  /// `POST /api/admin/users/{id}/sessions/revoke`: the number of sessions
  /// that ended.
  Future<Result<int>> revokeSessions(String userId);
}
