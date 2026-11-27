import 'package:dio/dio.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/report_queries.dart';
import '../models/access_report_dtos.dart';
import '../models/security_dtos.dart';

/// The `/api/admin/security/*` and `/api/admin/reports/access` routes. The
/// picked days go out as `from` (the first day) and `to` (the day after the
/// last day, exclusive), both UTC midnight.
class SecurityRemoteDataSource {
  SecurityRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Paged<IncidentDto>> incidents(
    IncidentQuery q, {
    required int page,
    required int pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.incidents(
        from: q.span?.from,
        to: q.span?.toExclusive,
        type: q.type?.apiName,
        userId: q.userId,
        ip: q.ip,
        page: page,
        pageSize: pageSize,
      ),
    );
    return Paged.fromJson(asJsonObject(response.data), IncidentDto.fromJson);
  }

  Future<Paged<LoginAttemptDto>> loginAttempts(
    LoginAttemptQuery q, {
    required int page,
    required int pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.loginAttempts(
        from: q.span?.from,
        to: q.span?.toExclusive,
        email: q.email,
        ip: q.ip,
        outcome: q.outcome?.apiName,
        page: page,
        pageSize: pageSize,
      ),
    );
    return Paged.fromJson(
      asJsonObject(response.data),
      LoginAttemptDto.fromJson,
    );
  }

  Future<Paged<AuditLogDto>> auditLogs(
    AuditQuery q, {
    required int page,
    required int pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.auditLogs(
        from: q.span?.from,
        to: q.span?.toExclusive,
        action: q.action,
        userId: q.userId,
        entityType: q.entityType,
        ip: q.ip,
        page: page,
        pageSize: pageSize,
      ),
    );
    return Paged.fromJson(asJsonObject(response.data), AuditLogDto.fromJson);
  }

  Future<Paged<AccessUserReportDto>> accessReport(
    AccessQuery q, {
    required int page,
    required int pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.accessReport(
        from: q.span?.from,
        to: q.span?.toExclusive,
        userId: q.userId,
        page: page,
        pageSize: pageSize,
      ),
    );
    // The access report has no `totalPages`: `Paged.fromJson` works it out.
    return Paged.fromJson(
      asJsonObject(response.data),
      AccessUserReportDto.fromJson,
    );
  }
}
