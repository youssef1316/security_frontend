import '../../../../core/error/result.dart';
import '../entities/department.dart';
import '../repositories/director_repository.dart';

class ListDepartments {
  const ListDepartments(this._repo);

  final DirectorRepository _repo;

  Future<Result<List<Department>>> call() => _repo.listDepartments();
}
