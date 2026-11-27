import '../../../../core/error/result.dart';
import '../entities/issued_password.dart';
import '../repositories/admin_repository.dart';

class ResetTemporaryPassword {
  const ResetTemporaryPassword(this._repo);

  final AdminRepository _repo;

  Future<Result<IssuedPassword>> call(String userId) =>
      _repo.resetTemporaryPassword(userId);
}
