import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../models/staff_submission_dto.dart';
import '../models/submission_dto.dart';

class SubmissionRemoteDataSource {
  SubmissionRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Paged<SubmissionDto>> listMine({int? page, int? pageSize}) async {
    final response = await _dio.get<Object?>(
      ApiPaths.studentSubmissions(page: page, pageSize: pageSize),
    );
    return Paged.fromJson(asJsonObject(response.data), SubmissionDto.fromJson);
  }

  /// Multipart with exactly one part, the file (`file`). A student upload has
  /// no text fields (the server ignores them), and no field is added.
  Future<SubmissionDto> submit({
    required String offeringId,
    required String assignmentId,
    required String filename,
    required Uint8List bytes,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final form = FormData()
      ..files.add(
        MapEntry('file', MultipartFile.fromBytes(bytes, filename: filename)),
      );
    final response = await _dio.post<Object?>(
      ApiPaths.assignmentSubmissions(offeringId, assignmentId),
      data: form,
      onSendProgress: onSendProgress,
    );
    return SubmissionDto.fromJson(asJsonObject(response.data));
  }

  Future<Paged<StaffSubmissionDto>> listForAssignment(
    String offeringId,
    String assignmentId, {
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.assignmentSubmissions(
        offeringId,
        assignmentId,
        page: page,
        pageSize: pageSize,
      ),
    );
    return Paged.fromJson(
      asJsonObject(response.data),
      StaffSubmissionDto.fromJson,
    );
  }
}
