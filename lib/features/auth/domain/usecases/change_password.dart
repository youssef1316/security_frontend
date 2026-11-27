import '../../../../core/error/result.dart';
import '../repositories/auth_repository.dart';

class ChangePassword {
  const ChangePassword(this._repo);

  final AuthRepository _repo;

  Future<Result<void>> call(String currentPassword, String newPassword) =>
      _repo.changePassword(currentPassword, newPassword);
}
