import '../../../../core/auth/role.dart';
import '../../../../core/error/result.dart';
import '../repositories/admin_repository.dart';

class AssignRole {
  const AssignRole(this._repo);

  final AdminRepository _repo;

  Future<Result<void>> call(String userId, Role role, {String? departmentId}) =>
      _repo.assignRole(userId, role, departmentId: departmentId);
}
