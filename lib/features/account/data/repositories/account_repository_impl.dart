import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/user_session.dart';
import '../../domain/repositories/account_repository.dart';
import '../datasources/account_remote_data_source.dart';

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._remote);

  final AccountRemoteDataSource _remote;

  @override
  Future<Result<List<UserSession>>> listMySessions() => guard(
    () async => [for (final dto in await _remote.mySessions()) dto.toEntity()],
  );

  @override
  Future<Result<void>> revokeSession(String id) =>
      guard(() => _remote.revoke(id));
}
