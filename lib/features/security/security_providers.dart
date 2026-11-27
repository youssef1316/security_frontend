import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/security_remote_data_source.dart';
import 'data/repositories/security_repository_impl.dart';
import 'domain/repositories/security_repository.dart';
import 'domain/usecases/get_access_report.dart';
import 'domain/usecases/list_audit_logs.dart';
import 'domain/usecases/list_incidents.dart';
import 'domain/usecases/list_login_attempts.dart';

part 'security_providers.g.dart';

@riverpod
SecurityRemoteDataSource securityRemoteDataSource(Ref ref) =>
    SecurityRemoteDataSource(ref.watch(dioProvider));

@riverpod
SecurityRepository securityRepository(Ref ref) =>
    SecurityRepositoryImpl(ref.watch(securityRemoteDataSourceProvider));

@riverpod
ListIncidents listIncidents(Ref ref) =>
    ListIncidents(ref.watch(securityRepositoryProvider));

@riverpod
ListLoginAttempts listLoginAttempts(Ref ref) =>
    ListLoginAttempts(ref.watch(securityRepositoryProvider));

@riverpod
ListAuditLogs listAuditLogs(Ref ref) =>
    ListAuditLogs(ref.watch(securityRepositoryProvider));

@riverpod
GetAccessReport getAccessReport(Ref ref) =>
    GetAccessReport(ref.watch(securityRepositoryProvider));
