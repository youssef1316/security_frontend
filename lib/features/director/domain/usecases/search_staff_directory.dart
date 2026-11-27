import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/staff.dart';
import '../repositories/director_repository.dart';

class SearchStaffDirectory {
  const SearchStaffDirectory(this._repo);

  final DirectorRepository _repo;

  Future<Result<Paged<StaffDirectoryEntry>>> call({
    required StaffRole role,
    String? query,
    int? page,
    int? pageSize,
  }) => _repo.searchStaffDirectory(
    role: role,
    query: query,
    page: page,
    pageSize: pageSize,
  );
}
