import '../../../../core/error/result.dart';
import '../repositories/admin_repository.dart';

class DeleteUser {
  const DeleteUser(this._repo);

  final AdminRepository _repo;

  Future<Result<void>> call(String userId) => _repo.deleteUser(userId);
}
