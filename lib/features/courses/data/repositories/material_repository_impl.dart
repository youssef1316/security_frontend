import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../../../core/network/paged.dart';
import '../../domain/entities/course_material.dart';
import '../../../submissions/domain/repositories/submission_repository.dart'
    show UploadProgress;
import '../../domain/repositories/material_repository.dart';
import '../datasources/course_remote_data_source.dart';
import '../paged_mapping.dart';

class MaterialRepositoryImpl implements MaterialRepository {
  MaterialRepositoryImpl(this._remote);

  final CourseRemoteDataSource _remote;

  @override
  Future<Result<Paged<CourseMaterial>>> list(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.materials(offeringId, page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<CourseMaterial>> upload(
    String offeringId, {
    String? title,
    DateTime? visibleFrom,
    bool hidden = false,
    int? week,
    required String filename,
    required Uint8List bytes,
    UploadProgress? onProgress,
  }) => guard(
    () async => (await _remote.uploadMaterial(
      offeringId,
      title: title,
      visibleFrom: visibleFrom,
      hidden: hidden,
      week: week,
      filename: filename,
      bytes: bytes,
      onSendProgress: onProgress,
    )).toEntity(),
  );

  @override
  Future<Result<void>> setVisibility(
    String offeringId,
    String materialId, {
    required bool hidden,
  }) => guard(
    () => _remote.setMaterialVisibility(offeringId, materialId, hidden: hidden),
  );

  @override
  Future<Result<void>> delete(String offeringId, String materialId) =>
      guard(() => _remote.deleteMaterial(offeringId, materialId));
}
