import '../../../../core/error/result.dart';
import '../entities/user_patch.dart';
import '../repositories/admin_repository.dart';

class UpdateUser {
  const UpdateUser(this._repo);

  final AdminRepository _repo;

  Future<Result<void>> call(String userId, UserPatch patch) =>
      _repo.updateUser(userId, patch);
}
