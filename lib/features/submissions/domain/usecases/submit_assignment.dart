import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../entities/submission.dart';
import '../repositories/submission_repository.dart';

class SubmitAssignment {
  const SubmitAssignment(this._repo);

  final SubmissionRepository _repo;

  Future<Result<Submission>> call({
    required String offeringId,
    required String assignmentId,
    required String filename,
    required Uint8List bytes,
    UploadProgress? onProgress,
  }) => _repo.submit(
    offeringId: offeringId,
    assignmentId: assignmentId,
    filename: filename,
    bytes: bytes,
    onProgress: onProgress,
  );
}
