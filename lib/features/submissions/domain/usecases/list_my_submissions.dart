import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/submission.dart';
import '../repositories/submission_repository.dart';

class ListMySubmissions {
  const ListMySubmissions(this._repo);

  final SubmissionRepository _repo;

  Future<Result<Paged<Submission>>> call({int? page, int? pageSize}) =>
      _repo.listMine(page: page, pageSize: pageSize);
}
