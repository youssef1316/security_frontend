import 'package:dio/dio.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../models/admin_dtos.dart';
import '../models/admin_request_dtos.dart';

/// The `/api/admin/users*` routes.
class AdminRemoteDataSource {
  AdminRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Paged<AdminUserDto>> users({
    String? query,
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.adminUsers(q: query, page: page, pageSize: pageSize),
    );
    return Paged.fromJson(asJsonObject(response.data), AdminUserDto.fromJson);
  }

  Future<CreatedUserDto> create(CreateUserRequestDto request) async {
    final response = await _dio.post<Object?>(
      ApiPaths.adminUsers(),
      data: request.toJson(),
    );
    return CreatedUserDto.fromJson(asJsonObject(response.data));
  }

  /// The `200` body is not read: the page loads the user again.
  Future<void> update(String userId, UpdateUserRequestDto request) async {
    await _dio.patch<Object?>(
      ApiPaths.adminUser(userId),
      data: request.toJson(),
    );
  }

  /// The `200` body is not read: the page loads the user again.
  Future<void> assignRole(String userId, Role role) async {
    await _dio.post<Object?>(
      ApiPaths.adminUserRoles(userId),
      data: AssignRoleRequestDto(role: role).toJson(),
    );
  }

  Future<void> revokeRole(String userId, Role role) async {
    await _dio.delete<Object?>(ApiPaths.adminUserRole(userId, role.apiName));
  }

  Future<TemporaryPasswordDto> resetPassword(String userId) async {
    final response = await _dio.post<Object?>(
      ApiPaths.adminUserTemporaryPassword(userId),
    );
    return TemporaryPasswordDto.fromJson(asJsonObject(response.data));
  }

  Future<int> revokeSessions(String userId) async {
    final response = await _dio.post<Object?>(
      ApiPaths.adminUserSessionsRevoke(userId),
    );
    return SessionsRevokedDto.fromJson(
      asJsonObject(response.data),
    ).revokedCount;
  }
}
