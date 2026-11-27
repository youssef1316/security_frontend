import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/admin_user.dart';
import '../repositories/admin_repository.dart';

class ListUsers {
  const ListUsers(this._repo);

  final AdminRepository _repo;

  Future<Result<Paged<AdminUser>>> call({
    String? query,
    int? page,
    int? pageSize,
  }) => _repo.listUsers(query: query, page: page, pageSize: pageSize);
}
