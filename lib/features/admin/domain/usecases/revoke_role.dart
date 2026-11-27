import '../../../../core/auth/role.dart';
import '../../../../core/error/result.dart';
import '../repositories/admin_repository.dart';

class RevokeRole {
  const RevokeRole(this._repo);

  final AdminRepository _repo;

  Future<Result<void>> call(String userId, Role role) =>
      _repo.revokeRole(userId, role);
}
