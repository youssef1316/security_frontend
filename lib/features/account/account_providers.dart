import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/account_remote_data_source.dart';
import 'data/repositories/account_repository_impl.dart';
import 'domain/repositories/account_repository.dart';
import 'domain/usecases/list_my_sessions.dart';
import 'domain/usecases/revoke_session.dart';

part 'account_providers.g.dart';

@riverpod
AccountRemoteDataSource accountRemoteDataSource(Ref ref) =>
    AccountRemoteDataSource(ref.watch(dioProvider));

@riverpod
AccountRepository accountRepository(Ref ref) =>
    AccountRepositoryImpl(ref.watch(accountRemoteDataSourceProvider));

@riverpod
ListMySessions listMySessions(Ref ref) =>
    ListMySessions(ref.watch(accountRepositoryProvider));

@riverpod
RevokeSession revokeSession(Ref ref) =>
    RevokeSession(ref.watch(accountRepositoryProvider));
