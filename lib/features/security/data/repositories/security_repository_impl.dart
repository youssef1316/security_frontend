import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/access_report.dart';
import '../../domain/entities/audit_entry.dart';
import '../../domain/entities/incident.dart';
import '../../domain/entities/login_attempt.dart';
import '../../domain/entities/report_queries.dart';
import '../../domain/repositories/security_repository.dart';
import '../datasources/security_remote_data_source.dart';

class SecurityRepositoryImpl implements SecurityRepository {
  SecurityRepositoryImpl(this._remote);

  final SecurityRemoteDataSource _remote;

  @override
  Future<Result<Paged<Incident>>> incidents(
    IncidentQuery query, {
    required int page,
    required int pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.incidents(query, page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<Paged<LoginAttempt>>> loginAttempts(
    LoginAttemptQuery query, {
    required int page,
    required int pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.loginAttempts(query, page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<Paged<AuditEntry>>> auditLogs(
    AuditQuery query, {
    required int page,
    required int pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.auditLogs(query, page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<Paged<AccessUserReport>>> accessReport(
    AccessQuery query, {
    required int page,
    required int pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.accessReport(query, page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );
}
