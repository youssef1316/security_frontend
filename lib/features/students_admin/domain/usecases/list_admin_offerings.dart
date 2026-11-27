import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/admin_offering.dart';
import '../repositories/students_admin_repository.dart';

class ListAdminOfferings {
  const ListAdminOfferings(this._repo);

  final StudentsAdminRepository _repo;

  Future<Result<Paged<AdminOffering>>> call({int? page, int? pageSize}) =>
      _repo.listOfferings(page: page, pageSize: pageSize);
}
