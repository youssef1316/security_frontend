import '../../../../core/error/result.dart';
import '../repositories/account_repository.dart';

class RevokeSession {
  const RevokeSession(this._repo);

  final AccountRepository _repo;

  Future<Result<void>> call(String id) => _repo.revokeSession(id);
}
