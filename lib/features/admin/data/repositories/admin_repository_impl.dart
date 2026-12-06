import '../../../../core/auth/role.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/admin_user.dart';
import '../../domain/entities/issued_password.dart';
import '../../domain/entities/new_account_input.dart';
import '../../domain/entities/user_patch.dart';
import '../../domain/repositories/admin_repository.dart';
import '../datasources/admin_remote_data_source.dart';
import '../models/admin_request_dtos.dart';

class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl(this._remote);

  final AdminRemoteDataSource _remote;

  @override
  Future<Result<Paged<AdminUser>>> listUsers({
    String? query,
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.users(query: query, page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<CreatedAccount>> createUser(NewAccountInput input) => guard(
    () async => (await _remote.create(
      CreateUserRequestDto.fromInput(input),
    )).toEntity(),
  );

  @override
  Future<Result<void>> updateUser(String userId, UserPatch patch) => guard(
    () => _remote.update(userId, UpdateUserRequestDto.fromPatch(patch)),
  );

  @override
  Future<Result<void>> assignRole(
    String userId,
    Role role, {
    String? departmentId,
  }) =>
      guard(() => _remote.assignRole(userId, role, departmentId: departmentId));

  @override
  Future<Result<void>> revokeRole(String userId, Role role) =>
      guard(() => _remote.revokeRole(userId, role));

  @override
  Future<Result<void>> deleteUser(String userId) =>
      guard(() => _remote.deleteUser(userId));

  @override
  Future<Result<IssuedPassword>> resetTemporaryPassword(String userId) =>
      guard(() async => (await _remote.resetPassword(userId)).toEntity());

  @override
  Future<Result<int>> revokeSessions(String userId) =>
      guard(() => _remote.revokeSessions(userId));
}
