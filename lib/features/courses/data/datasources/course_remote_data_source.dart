import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../models/material_dto.dart';
import '../models/offering_dtos.dart';
import '../paged_mapping.dart';

/// Builds the multipart body of a material upload. dio writes all `fields`
/// before the `files`, so the order is: `title` (when given), `visibleFrom`
/// (when given, UTC ISO 8601), `hidden` (`true` or `false`), `week` (1 to 12,
/// when given), then the one file part named `file`, and nothing after it. The server answers `400 upload.single_file_only` for any
/// other order. An empty title is left out (the server then uses the file
/// name).
FormData buildMaterialUploadForm({
  String? title,
  DateTime? visibleFrom,
  bool hidden = false,
  int? week,
  required String filename,
  required Uint8List bytes,
}) {
  final cleanTitle = title?.trim();
  return FormData()
    ..fields.addAll([
      if (cleanTitle != null && cleanTitle.isNotEmpty)
        MapEntry('title', cleanTitle),
      if (visibleFrom != null)
        MapEntry('visibleFrom', visibleFrom.toUtc().toIso8601String()),
      MapEntry('hidden', hidden ? 'true' : 'false'),
      if (week != null) MapEntry('week', '$week'),
    ])
    ..files.add(
      MapEntry('file', MultipartFile.fromBytes(bytes, filename: filename)),
    );
}

/// The offering lists and the materials (list, upload, delete).
class CourseRemoteDataSource {
  CourseRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Paged<StudentOfferingDto>> studentOfferings({
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.studentOfferings(page: page, pageSize: pageSize),
    );
    return Paged.fromJson(
      asJsonObject(response.data),
      StudentOfferingDto.fromJson,
    );
  }

  Future<Paged<StaffOfferingDto>> staffOfferings({
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.staffOfferings(page: page, pageSize: pageSize),
    );
    return Paged.fromJson(
      asJsonObject(response.data),
      StaffOfferingDto.fromJson,
    );
  }

  Future<Paged<DirectedOfferingDto>> directedOfferings({
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.directorOfferings(page: page, pageSize: pageSize),
    );
    return Paged.fromJson(
      asJsonObject(response.data),
      DirectedOfferingDto.fromJson,
    );
  }

  Future<Paged<MaterialDto>> materials(
    String offeringId, {
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.materials(offeringId, page: page, pageSize: pageSize),
    );
    return Paged.fromJson(asJsonObject(response.data), MaterialDto.fromJson);
  }

  Future<MaterialDto> uploadMaterial(
    String offeringId, {
    String? title,
    DateTime? visibleFrom,
    bool hidden = false,
    int? week,
    required String filename,
    required Uint8List bytes,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final response = await _dio.post<Object?>(
      ApiPaths.materials(offeringId),
      data: buildMaterialUploadForm(
        title: title,
        visibleFrom: visibleFrom,
        hidden: hidden,
        week: week,
        filename: filename,
        bytes: bytes,
      ),
      onSendProgress: onSendProgress,
    );
    return MaterialDto.fromJson(asJsonObject(response.data));
  }

  /// `PATCH .../materials/{materialId}/visibility` with `{hidden}`. The body of
  /// the answer is not read.
  Future<void> setMaterialVisibility(
    String offeringId,
    String materialId, {
    required bool hidden,
  }) async {
    await _dio.patch<Object?>(
      ApiPaths.materialVisibility(offeringId, materialId),
      data: {'hidden': hidden},
    );
  }

  Future<void> deleteMaterial(String offeringId, String materialId) async {
    await _dio.delete<Object?>(ApiPaths.material(offeringId, materialId));
  }
}
