import 'package:dio/dio.dart';

import '../../../../core/network/api_paths.dart';
import '../models/login_dtos.dart';
import '../models/me_dto.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._dio);

  final Dio _dio;

  Future<LoginResponseDto> login(LoginRequestDto request) async {
    final response = await _dio.post<Object?>(
      ApiPaths.login,
      data: request.toJson(),
    );
    return LoginResponseDto.fromJson(_json(response));
  }

  Future<MeDto> me() async {
    final response = await _dio.get<Object?>(ApiPaths.me);
    return MeDto.fromJson(_json(response));
  }

  Future<void> logout() async {
    await _dio.post<Object?>(ApiPaths.logout);
  }

  Future<void> changePassword(ChangePasswordRequestDto request) async {
    await _dio.post<Object?>(ApiPaths.changePassword, data: request.toJson());
  }

  Map<String, dynamic> _json(Response<Object?> response) {
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    throw const FormatException('Unexpected response');
  }
}
