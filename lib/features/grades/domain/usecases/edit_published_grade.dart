import '../../../../core/error/result.dart';
import '../entities/grade_edit.dart';
import '../entities/submission_grade.dart';
import '../repositories/grade_repository.dart';

class EditPublishedGrade {
  const EditPublishedGrade(this._repo);

  final GradeRepository _repo;

  Future<Result<SubmissionGrade>> call(
    String offeringId,
    String submissionId, {
    required String etag,
    required GradeEdit edit,
  }) => _repo.editPublished(offeringId, submissionId, etag: etag, edit: edit);
}
