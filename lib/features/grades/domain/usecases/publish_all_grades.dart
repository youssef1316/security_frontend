import '../../../../core/error/result.dart';
import '../entities/bulk_publish_result.dart';
import '../repositories/grade_repository.dart';

class PublishAllGrades {
  const PublishAllGrades(this._repo);

  final GradeRepository _repo;

  Future<Result<BulkPublishResult>> call(
    String offeringId,
    String assignmentId,
  ) => _repo.publishAll(offeringId, assignmentId);
}
