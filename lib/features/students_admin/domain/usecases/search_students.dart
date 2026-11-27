import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/student_lookup_entry.dart';
import '../repositories/students_admin_repository.dart';

class SearchStudents {
  const SearchStudents(this._repo);

  final StudentsAdminRepository _repo;

  Future<Result<Paged<StudentLookupEntry>>> call({
    String? query,
    int? page,
    int? pageSize,
  }) => _repo.searchStudents(query: query, page: page, pageSize: pageSize);
}
