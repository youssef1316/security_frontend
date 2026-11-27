import '../../../../core/error/result.dart';
import '../entities/user_session.dart';
import '../repositories/account_repository.dart';

class ListMySessions {
  const ListMySessions(this._repo);

  final AccountRepository _repo;

  Future<Result<List<UserSession>>> call() => _repo.listMySessions();
}
