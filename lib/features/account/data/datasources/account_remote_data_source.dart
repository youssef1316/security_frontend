import 'package:dio/dio.dart';

import '../../../../core/network/api_paths.dart';
import '../models/session_dto.dart';

class AccountRemoteDataSource {
  AccountRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<SessionDto>> mySessions() async {
    final response = await _dio.get<Object?>(ApiPaths.mySessions);
    final data = response.data;
    if (data is! List) throw const FormatException('Unexpected response');
    return [
      for (final item in data)
        if (item is Map<String, dynamic>)
          SessionDto.fromJson(item)
        else
          throw const FormatException('Unexpected item'),
    ];
  }

  Future<void> revoke(String id) async {
    await _dio.delete<Object?>(ApiPaths.mySession(id));
  }
}
