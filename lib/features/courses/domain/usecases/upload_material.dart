import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../../../submissions/domain/repositories/submission_repository.dart'
    show UploadProgress;
import '../entities/course_material.dart';
import '../repositories/material_repository.dart';

class UploadMaterial {
  const UploadMaterial(this._repo);

  final MaterialRepository _repo;

  Future<Result<CourseMaterial>> call(
    String offeringId, {
    String? title,
    DateTime? visibleFrom,
    bool hidden = false,
    int? week,
    required String filename,
    required Uint8List bytes,
    UploadProgress? onProgress,
  }) => _repo.upload(
    offeringId,
    title: title,
    visibleFrom: visibleFrom,
    hidden: hidden,
    week: week,
    filename: filename,
    bytes: bytes,
    onProgress: onProgress,
  );
}
