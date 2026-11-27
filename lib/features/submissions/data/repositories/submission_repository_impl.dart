import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/staff_submission.dart';
import '../../domain/entities/submission.dart';
import '../../domain/repositories/submission_repository.dart';
import '../datasources/submission_remote_data_source.dart';

class SubmissionRepositoryImpl implements SubmissionRepository {
  SubmissionRepositoryImpl(this._remote);

  final SubmissionRemoteDataSource _remote;

  @override
  Future<Result<Paged<Submission>>> listMine({int? page, int? pageSize}) =>
      guard(
        () async => mapPaged(
          await _remote.listMine(page: page, pageSize: pageSize),
          (dto) => dto.toEntity(),
        ),
      );

  @override
  Future<Result<Submission>> submit({
    required String offeringId,
    required String assignmentId,
    required String filename,
    required Uint8List bytes,
    UploadProgress? onProgress,
  }) => guard(
    () async => (await _remote.submit(
      offeringId: offeringId,
      assignmentId: assignmentId,
      filename: filename,
      bytes: bytes,
      onSendProgress: onProgress,
    )).toEntity(),
  );

  @override
  Future<Result<Paged<StaffSubmission>>> listForAssignment(
    String offeringId,
    String assignmentId, {
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.listForAssignment(
        offeringId,
        assignmentId,
        page: page,
        pageSize: pageSize,
      ),
      (dto) => dto.toEntity(),
    ),
  );
}
