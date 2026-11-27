import '../../../../core/error/result.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

class Login {
  const Login(this._repo);

  final AuthRepository _repo;

  Future<Result<AppUser>> call(String email, String password) =>
      _repo.login(email, password);
}
