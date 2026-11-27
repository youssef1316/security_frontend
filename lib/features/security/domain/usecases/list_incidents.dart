import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/incident.dart';
import '../entities/report_queries.dart';
import '../repositories/security_repository.dart';

class ListIncidents {
  const ListIncidents(this._repo);

  final SecurityRepository _repo;

  Future<Result<Paged<Incident>>> call(
    IncidentQuery query, {
    required int page,
    required int pageSize,
  }) => _repo.incidents(query, page: page, pageSize: pageSize);
}
