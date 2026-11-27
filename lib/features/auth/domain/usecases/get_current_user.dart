import '../../../../core/error/result.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

class GetCurrentUser {
  const GetCurrentUser(this._repo);

  final AuthRepository _repo;

  Future<Result<AppUser>> call() => _repo.currentUser();
}
