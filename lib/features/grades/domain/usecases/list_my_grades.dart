import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/student_grade.dart';
import '../repositories/grade_repository.dart';

class ListMyGrades {
  const ListMyGrades(this._repo);

  final GradeRepository _repo;

  Future<Result<Paged<StudentGrade>>> call({int? page, int? pageSize}) =>
      _repo.listMine(page: page, pageSize: pageSize);
}
