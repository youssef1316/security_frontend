import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../../submissions/domain/repositories/submission_repository.dart'
    show UploadProgress;
import '../entities/course_material.dart';

abstract interface class MaterialRepository {
  /// `GET /api/offerings/{offeringId}/materials`, newest first.
  Future<Result<Paged<CourseMaterial>>> list(
    String offeringId, {
    int? page,
    int? pageSize,
  });

  /// `POST /api/offerings/{offeringId}/materials` (multipart). The optional
  /// text fields `title` and `visibleFrom` (sent as UTC ISO 8601) are written
  /// first, then exactly one file part, then nothing.
  Future<Result<CourseMaterial>> upload(
    String offeringId, {
    String? title,
    DateTime? visibleFrom,
    required String filename,
    required Uint8List bytes,
    UploadProgress? onProgress,
  });

  /// `DELETE /api/offerings/{offeringId}/materials/{materialId}` (soft delete).
  Future<Result<void>> delete(String offeringId, String materialId);
}
