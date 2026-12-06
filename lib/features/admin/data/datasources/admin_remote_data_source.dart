import 'package:dio/dio.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/accounts_scope.dart';
import '../models/admin_dtos.dart';
import '../models/admin_request_dtos.dart';

/// The `/api/admin/users*` routes, or (with [AccountsScope.students]) the
/// `/api/students-admin/students/accounts*` routes. Both answer with the same
/// shapes. The role routes exist for the System Admin only.
class AdminRemoteDataSource {
  AdminRemoteDataSource(this._dio, {this.scope = AccountsScope.admin});

  final Dio _dio;
  final AccountsScope scope;

  bool get _students => scope == AccountsScope.students;

  Future<Paged<AdminUserDto>> users({
    String? query,
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      _students
          ? ApiPaths.studentAccounts(q: query, page: page, pageSize: pageSize)
          : ApiPaths.adminUsers(q: query, page: page, pageSize: pageSize),
    );
    return Paged.fromJson(asJsonObject(response.data), AdminUserDto.fromJson);
  }

  Future<CreatedUserDto> create(CreateUserRequestDto request) async {
    final response = await _dio.post<Object?>(
      _students ? ApiPaths.studentAccounts() : ApiPaths.adminUsers(),
      // A student account is always a Student: the body has no role key.
      data: _students ? (request.toJson()..remove('role')) : request.toJson(),
    );
    return CreatedUserDto.fromJson(asJsonObject(response.data));
  }

  /// The `200` body is not read: the page loads the user again.
  Future<void> update(String userId, UpdateUserRequestDto request) async {
    await _dio.patch<Object?>(
      _students ? ApiPaths.studentAccount(userId) : ApiPaths.adminUser(userId),
      data: request.toJson(),
    );
  }

  /// The `200` body is not read: the page loads the user again.
  Future<void> assignRole(
    String userId,
    Role role, {
    String? departmentId,
  }) async {
    _requireRoleRoutes();
    await _dio.post<Object?>(
      ApiPaths.adminUserRoles(userId),
      data: AssignRoleRequestDto(
        role: role,
        departmentId: departmentId,
      ).toJson(),
    );
  }

  Future<void> revokeRole(String userId, Role role) async {
    _requireRoleRoutes();
    await _dio.delete<Object?>(ApiPaths.adminUserRole(userId, role.apiName));
  }

  /// `DELETE /api/admin/users/{id}`: `204`, no body. System Admin only.
  Future<void> deleteUser(String userId) async {
    if (!scope.canDeleteAccounts) {
      throw UnsupportedError('The Students Admin cannot delete accounts.');
    }
    await _dio.delete<Object?>(ApiPaths.adminUser(userId));
  }

  Future<TemporaryPasswordDto> resetPassword(String userId) async {
    final response = await _dio.post<Object?>(
      _students
          ? ApiPaths.studentAccountTemporaryPassword(userId)
          : ApiPaths.adminUserTemporaryPassword(userId),
    );
    return TemporaryPasswordDto.fromJson(asJsonObject(response.data));
  }

  Future<int> revokeSessions(String userId) async {
    final response = await _dio.post<Object?>(
      _students
          ? ApiPaths.studentAccountSessionsRevoke(userId)
          : ApiPaths.adminUserSessionsRevoke(userId),
    );
    return SessionsRevokedDto.fromJson(
      asJsonObject(response.data),
    ).revokedCount;
  }

  // The Students Admin has no role route: refuse here, never send.
  void _requireRoleRoutes() {
    if (!scope.canManageRoles) {
      throw UnsupportedError('The Students Admin has no role routes.');
    }
  }
}
