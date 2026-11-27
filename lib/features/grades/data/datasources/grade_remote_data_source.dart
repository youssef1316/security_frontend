import 'package:dio/dio.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/grade_edit.dart';
import '../../domain/entities/grade_input.dart';
import '../models/bulk_publish_result_dto.dart';
import '../models/edit_grade_request_dto.dart';
import '../models/grade_dto.dart';
import '../models/save_grade_request_dto.dart';
import '../models/student_grade_dto.dart';

class GradeRemoteDataSource {
  GradeRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Paged<StudentGradeDto>> listMine({int? page, int? pageSize}) async {
    final response = await _dio.get<Object?>(
      ApiPaths.studentGrades(page: page, pageSize: pageSize),
    );
    return Paged.fromJson(
      asJsonObject(response.data),
      StudentGradeDto.fromJson,
    );
  }

  Future<GradeDto> saveDraft(
    String offeringId,
    String submissionId,
    GradeInput input,
  ) async {
    final response = await _dio.put<Object?>(
      ApiPaths.grade(offeringId, submissionId),
      data: SaveGradeRequestDto.fromInput(input).toJson(),
    );
    return GradeDto.fromJson(asJsonObject(response.data));
  }

  Future<GradeDto> publish(String offeringId, String submissionId) async {
    final response = await _dio.post<Object?>(
      ApiPaths.publishGrade(offeringId, submissionId),
    );
    return GradeDto.fromJson(asJsonObject(response.data));
  }

  Future<BulkPublishResultDto> publishAll(
    String offeringId,
    String assignmentId,
  ) async {
    final response = await _dio.post<Object?>(
      ApiPaths.publishAllGrades(offeringId, assignmentId),
    );
    return BulkPublishResultDto.fromJson(asJsonObject(response.data));
  }

  /// `PATCH` (Course Director). [etag] is sent exactly as received, quotes
  /// included, in the `If-Match` header. The new version is the `etag` of the
  /// body (the `ETag` header is used when the body has none).
  Future<GradeDto> editPublished(
    String offeringId,
    String submissionId, {
    required String etag,
    required GradeEdit edit,
  }) async {
    final response = await _dio.patch<Object?>(
      ApiPaths.grade(offeringId, submissionId),
      data: EditGradeRequestDto.fromEdit(edit).toJson(),
      options: Options(headers: {'If-Match': etag}),
    );
    final json = Map<String, dynamic>.of(asJsonObject(response.data));
    json['etag'] ??= response.headers.value('etag');
    return GradeDto.fromJson(json);
  }
}
