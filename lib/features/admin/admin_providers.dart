import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/admin_remote_data_source.dart';
import 'data/repositories/admin_repository_impl.dart';
import 'domain/repositories/admin_repository.dart';
import 'domain/usecases/assign_role.dart';
import 'domain/usecases/create_user.dart';
import 'domain/usecases/find_admin_user.dart';
import 'domain/usecases/list_users.dart';
import 'domain/usecases/reset_temporary_password.dart';
import 'domain/usecases/revoke_role.dart';
import 'domain/usecases/revoke_user_sessions.dart';
import 'domain/usecases/update_user.dart';

part 'admin_providers.g.dart';

@riverpod
AdminRemoteDataSource adminRemoteDataSource(Ref ref) =>
    AdminRemoteDataSource(ref.watch(dioProvider));

@riverpod
AdminRepository adminRepository(Ref ref) =>
    AdminRepositoryImpl(ref.watch(adminRemoteDataSourceProvider));

@riverpod
ListUsers listUsers(Ref ref) => ListUsers(ref.watch(adminRepositoryProvider));

@riverpod
FindAdminUser findAdminUser(Ref ref) =>
    FindAdminUser(ref.watch(adminRepositoryProvider));

@riverpod
CreateUser createUser(Ref ref) =>
    CreateUser(ref.watch(adminRepositoryProvider));

@riverpod
UpdateUser updateUser(Ref ref) =>
    UpdateUser(ref.watch(adminRepositoryProvider));

@riverpod
AssignRole assignRole(Ref ref) =>
    AssignRole(ref.watch(adminRepositoryProvider));

@riverpod
RevokeRole revokeRole(Ref ref) =>
    RevokeRole(ref.watch(adminRepositoryProvider));

@riverpod
ResetTemporaryPassword resetTemporaryPassword(Ref ref) =>
    ResetTemporaryPassword(ref.watch(adminRepositoryProvider));

@riverpod
RevokeUserSessions revokeUserSessions(Ref ref) =>
    RevokeUserSessions(ref.watch(adminRepositoryProvider));
