import 'package:dio/dio.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/assignment_input.dart';
import '../models/assignment_dto.dart';
import '../models/assignment_request_dto.dart';

class AssignmentRemoteDataSource {
  AssignmentRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Paged<AssignmentDto>> list(
    String offeringId, {
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.assignments(offeringId, page: page, pageSize: pageSize),
    );
    return Paged.fromJson(asJsonObject(response.data), AssignmentDto.fromJson);
  }

  Future<AssignmentDto> create(String offeringId, AssignmentInput input) async {
    final response = await _dio.post<Object?>(
      ApiPaths.assignments(offeringId),
      data: AssignmentRequestDto.fromInput(input).toJson(),
    );
    return AssignmentDto.fromJson(asJsonObject(response.data));
  }

  Future<AssignmentDto> update(
    String offeringId,
    String assignmentId,
    AssignmentInput input,
  ) async {
    final response = await _dio.put<Object?>(
      ApiPaths.assignment(offeringId, assignmentId),
      data: AssignmentRequestDto.fromInput(input).toJson(),
    );
    return AssignmentDto.fromJson(asJsonObject(response.data));
  }
}
