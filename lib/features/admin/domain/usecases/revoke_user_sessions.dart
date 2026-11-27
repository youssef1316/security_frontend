import '../../../../core/error/result.dart';
import '../repositories/admin_repository.dart';

class RevokeUserSessions {
  const RevokeUserSessions(this._repo);

  final AdminRepository _repo;

  Future<Result<int>> call(String userId) => _repo.revokeSessions(userId);
}
