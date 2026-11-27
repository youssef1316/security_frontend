import '../../../../core/error/result.dart';
import '../entities/course.dart';
import '../repositories/director_repository.dart';

class CreateCourse {
  const CreateCourse(this._repo);

  final DirectorRepository _repo;

  Future<Result<CreatedCourse>> call(CourseInput input) =>
      _repo.createCourse(input);
}
