import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/access_report.dart';
import '../entities/report_queries.dart';
import '../repositories/security_repository.dart';

class GetAccessReport {
  const GetAccessReport(this._repo);

  final SecurityRepository _repo;

  Future<Result<Paged<AccessUserReport>>> call(
    AccessQuery query, {
    required int page,
    required int pageSize,
  }) => _repo.accessReport(query, page: page, pageSize: pageSize);
}
