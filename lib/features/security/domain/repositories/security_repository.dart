import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/access_report.dart';
import '../entities/audit_entry.dart';
import '../entities/incident.dart';
import '../entities/login_attempt.dart';
import '../entities/report_queries.dart';

/// The four System Admin report lists. Every call is written to the audit log
/// by the server.
abstract interface class SecurityRepository {
  /// `GET /api/admin/security/incidents`.
  Future<Result<Paged<Incident>>> incidents(
    IncidentQuery query, {
    required int page,
    required int pageSize,
  });

  /// `GET /api/admin/security/login-attempts`.
  Future<Result<Paged<LoginAttempt>>> loginAttempts(
    LoginAttemptQuery query, {
    required int page,
    required int pageSize,
  });

  /// `GET /api/admin/security/audit-logs`.
  Future<Result<Paged<AuditEntry>>> auditLogs(
    AuditQuery query, {
    required int page,
    required int pageSize,
  });

  /// `GET /api/admin/reports/access`: one item per user.
  Future<Result<Paged<AccessUserReport>>> accessReport(
    AccessQuery query, {
    required int page,
    required int pageSize,
  });
}
