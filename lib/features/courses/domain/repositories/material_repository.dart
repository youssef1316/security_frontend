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

  /// `POST /api/offerings/{offeringId}/materials` (multipart). The text
  /// fields `title` and `visibleFrom` (optional, UTC ISO 8601), `hidden` and
  /// `week` (optional, 1 to 12) are written first, then exactly one file
  /// part, then nothing.
  Future<Result<CourseMaterial>> upload(
    String offeringId, {
    String? title,
    DateTime? visibleFrom,
    bool hidden = false,
    int? week,
    required String filename,
    required Uint8List bytes,
    UploadProgress? onProgress,
  });

  /// `PATCH /api/offerings/{offeringId}/materials/{materialId}/visibility`
  /// with `{hidden}` (TA and Lecturer only).
  Future<Result<void>> setVisibility(
    String offeringId,
    String materialId, {
    required bool hidden,
  });

  /// `DELETE /api/offerings/{offeringId}/materials/{materialId}` (soft delete).
  Future<Result<void>> delete(String offeringId, String materialId);
}
