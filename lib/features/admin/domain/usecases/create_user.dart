import '../../../../core/error/result.dart';
import '../entities/issued_password.dart';
import '../entities/new_account_input.dart';
import '../repositories/admin_repository.dart';

class CreateUser {
  const CreateUser(this._repo);

  final AdminRepository _repo;

  Future<Result<CreatedAccount>> call(NewAccountInput input) =>
      _repo.createUser(input);
}
