import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/bulk_publish_result.dart';
import '../../domain/entities/grade_edit.dart';
import '../../domain/entities/grade_input.dart';
import '../../domain/entities/student_grade.dart';
import '../../domain/entities/submission_grade.dart';
import '../../domain/repositories/grade_repository.dart';
import '../datasources/grade_remote_data_source.dart';

class GradeRepositoryImpl implements GradeRepository {
  GradeRepositoryImpl(this._remote);

  final GradeRemoteDataSource _remote;

  @override
  Future<Result<Paged<StudentGrade>>> listMine({int? page, int? pageSize}) =>
      guard(
        () async => mapPaged(
          await _remote.listMine(page: page, pageSize: pageSize),
          (dto) => dto.toEntity(),
        ),
      );

  @override
  Future<Result<SubmissionGrade>> saveDraft(
    String offeringId,
    String submissionId,
    GradeInput input,
  ) => guard(
    () async =>
        (await _remote.saveDraft(offeringId, submissionId, input)).toEntity(),
  );

  @override
  Future<Result<SubmissionGrade>> publish(
    String offeringId,
    String submissionId,
  ) => guard(
    () async => (await _remote.publish(offeringId, submissionId)).toEntity(),
  );

  @override
  Future<Result<BulkPublishResult>> publishAll(
    String offeringId,
    String assignmentId,
  ) => guard(
    () async => (await _remote.publishAll(offeringId, assignmentId)).toEntity(),
  );

  @override
  Future<Result<SubmissionGrade>> editPublished(
    String offeringId,
    String submissionId, {
    required String etag,
    required GradeEdit edit,
  }) => guard(
    () async => (await _remote.editPublished(
      offeringId,
      submissionId,
      etag: etag,
      edit: edit,
    )).toEntity(),
  );
}
