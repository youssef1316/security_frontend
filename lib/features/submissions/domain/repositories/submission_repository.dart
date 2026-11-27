import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/staff_submission.dart';
import '../entities/submission.dart';

/// Called while the upload is sent: bytes [sent] of [total].
typedef UploadProgress = void Function(int sent, int total);

abstract interface class SubmissionRepository {
  /// `GET /api/student/submissions`, newest first.
  Future<Result<Paged<Submission>>> listMine({int? page, int? pageSize});

  /// `POST /api/offerings/{offeringId}/assignments/{assignmentId}/submissions`
  /// with exactly one file part and no other fields.
  Future<Result<Submission>> submit({
    required String offeringId,
    required String assignmentId,
    required String filename,
    required Uint8List bytes,
    UploadProgress? onProgress,
  });

  /// `GET /api/offerings/{offeringId}/assignments/{assignmentId}/submissions`
  /// (TA, Lecturer, Course Director): by student name, then attempt, each
  /// with its grade or none.
  Future<Result<Paged<StaffSubmission>>> listForAssignment(
    String offeringId,
    String assignmentId, {
    int? page,
    int? pageSize,
  });
}
