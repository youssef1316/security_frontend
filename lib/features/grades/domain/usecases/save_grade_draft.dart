import '../../../../core/error/result.dart';
import '../entities/grade_input.dart';
import '../entities/submission_grade.dart';
import '../repositories/grade_repository.dart';

class SaveGradeDraft {
  const SaveGradeDraft(this._repo);

  final GradeRepository _repo;

  Future<Result<SubmissionGrade>> call(
    String offeringId,
    String submissionId,
    GradeInput input,
  ) => _repo.saveDraft(offeringId, submissionId, input);
}
