import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/audit_entry.dart';
import '../entities/report_queries.dart';
import '../repositories/security_repository.dart';

class ListAuditLogs {
  const ListAuditLogs(this._repo);

  final SecurityRepository _repo;

  Future<Result<Paged<AuditEntry>>> call(
    AuditQuery query, {
    required int page,
    required int pageSize,
  }) => _repo.auditLogs(query, page: page, pageSize: pageSize);
}
