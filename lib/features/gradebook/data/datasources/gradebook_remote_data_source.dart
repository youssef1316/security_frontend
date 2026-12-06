import 'package:dio/dio.dart';

import '../../../../core/network/api_paths.dart';
import '../../../courses/data/paged_mapping.dart';
import '../models/gradebook_dto.dart';

class GradebookRemoteDataSource {
  GradebookRemoteDataSource(this._dio);

  final Dio _dio;

  Future<GradebookDto> get(
    String offeringId, {
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.gradebook(offeringId, page: page, pageSize: pageSize),
    );
    return GradebookDto.fromJson(asJsonObject(response.data));
  }
}
