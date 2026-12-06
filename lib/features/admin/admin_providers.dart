import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/admin_remote_data_source.dart';
import 'data/repositories/admin_repository_impl.dart';
import 'domain/accounts_scope.dart';
import 'domain/repositories/admin_repository.dart';
import 'domain/usecases/assign_role.dart';
import 'domain/usecases/create_user.dart';
import 'domain/usecases/delete_user.dart';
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

/// The same data source on the Students Admin's student-account routes.
@riverpod
AdminRemoteDataSource studentAccountsRemoteDataSource(Ref ref) =>
    AdminRemoteDataSource(
      ref.watch(dioProvider),
      scope: AccountsScope.students,
    );

/// The System Admin's users (`/api/admin/users`).
@riverpod
AdminRepository adminRepository(Ref ref) =>
    AdminRepositoryImpl(ref.watch(adminRemoteDataSourceProvider));

/// The Students Admin's student accounts
/// (`/api/students-admin/students/accounts`).
@riverpod
AdminRepository studentAccountsRepository(Ref ref) =>
    AdminRepositoryImpl(ref.watch(studentAccountsRemoteDataSourceProvider));

/// The repository of one [AccountsScope]: every use case below, and so every
/// user-management view model, reads its repository here.
@riverpod
AdminRepository accountsRepository(
  Ref ref, {
  AccountsScope scope = AccountsScope.admin,
}) => switch (scope) {
  AccountsScope.admin => ref.watch(adminRepositoryProvider),
  AccountsScope.students => ref.watch(studentAccountsRepositoryProvider),
};

@riverpod
ListUsers listUsers(Ref ref, {AccountsScope scope = AccountsScope.admin}) =>
    ListUsers(ref.watch(accountsRepositoryProvider(scope: scope)));

@riverpod
FindAdminUser findAdminUser(
  Ref ref, {
  AccountsScope scope = AccountsScope.admin,
}) => FindAdminUser(ref.watch(accountsRepositoryProvider(scope: scope)));

@riverpod
CreateUser createUser(Ref ref, {AccountsScope scope = AccountsScope.admin}) =>
    CreateUser(ref.watch(accountsRepositoryProvider(scope: scope)));

@riverpod
UpdateUser updateUser(Ref ref, {AccountsScope scope = AccountsScope.admin}) =>
    UpdateUser(ref.watch(accountsRepositoryProvider(scope: scope)));

@riverpod
AssignRole assignRole(Ref ref) =>
    AssignRole(ref.watch(adminRepositoryProvider));

@riverpod
RevokeRole revokeRole(Ref ref) =>
    RevokeRole(ref.watch(adminRepositoryProvider));

@riverpod
DeleteUser deleteUser(Ref ref) =>
    DeleteUser(ref.watch(adminRepositoryProvider));

@riverpod
ResetTemporaryPassword resetTemporaryPassword(
  Ref ref, {
  AccountsScope scope = AccountsScope.admin,
}) =>
    ResetTemporaryPassword(ref.watch(accountsRepositoryProvider(scope: scope)));

@riverpod
RevokeUserSessions revokeUserSessions(
  Ref ref, {
  AccountsScope scope = AccountsScope.admin,
}) => RevokeUserSessions(ref.watch(accountsRepositoryProvider(scope: scope)));
