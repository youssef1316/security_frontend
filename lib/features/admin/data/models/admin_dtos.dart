import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/utils/date_format.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/admin_user.dart';
import '../../domain/entities/issued_password.dart';

part 'admin_dtos.freezed.dart';
part 'admin_dtos.g.dart';

/// One role of a user in `GET /api/admin/users`: `{role, scopeType, scopeId}`
/// where `scopeType` is `global` or `course`.
@freezed
abstract class AdminRoleDto with _$AdminRoleDto {
  const factory AdminRoleDto({
    required String role,
    required String scopeType,
    String? scopeId,
  }) = _AdminRoleDto;

  factory AdminRoleDto.fromJson(Map<String, dynamic> json) =>
      _$AdminRoleDtoFromJson(json);
}

/// One user: `{id, email, fullName, universityId, departmentId, isActive,
/// mustChangePassword, isLockedOut, createdAt, roles}`.
@freezed
abstract class AdminUserDto with _$AdminUserDto {
  const AdminUserDto._();

  const factory AdminUserDto({
    required String id,
    required String email,
    required String fullName,
    String? universityId,
    String? departmentId,
    required bool isActive,
    required bool mustChangePassword,
    required bool isLockedOut,
    required String createdAt,
    @Default(<AdminRoleDto>[]) List<AdminRoleDto> roles,
  }) = _AdminUserDto;

  factory AdminUserDto.fromJson(Map<String, dynamic> json) =>
      _$AdminUserDtoFromJson(json);

  /// A role name this client does not know is left out (never guessed), as
  /// for `GET /api/me`. Two entries for the same role and scope kind show as
  /// one.
  AdminUser toEntity() {
    final seen = <UserRole>{};
    final known = <UserRole>[];
    for (final dto in roles) {
      final role = Role.fromApi(dto.role);
      if (role == null) continue;
      final entry = UserRole(role: role, global: dto.scopeType == 'global');
      if (seen.add(entry)) known.add(entry);
    }
    return AdminUser(
      id: id,
      email: email,
      fullName: fullName,
      universityId: universityId,
      departmentId: departmentId,
      isActive: isActive,
      mustChangePassword: mustChangePassword,
      isLockedOut: isLockedOut,
      createdAt: parseApiDateTime(createdAt),
      roles: List<UserRole>.unmodifiable(known),
    );
  }
}

/// The `201` body of `POST /api/admin/users`: `{user, temporaryPassword,
/// temporaryPasswordExpiresAt}`.
///
/// Written by hand (not generated) so that [toString] hides the password.
final class CreatedUserDto {
  const CreatedUserDto({
    required this.user,
    required this.temporaryPassword,
    required this.expiresAt,
  });

  factory CreatedUserDto.fromJson(Map<String, dynamic> json) => CreatedUserDto(
    user: AdminUserDto.fromJson(asJsonObject(json['user'])),
    temporaryPassword: _password(json['temporaryPassword']),
    expiresAt: json['temporaryPasswordExpiresAt'] as String,
  );

  final AdminUserDto user;
  final String temporaryPassword;
  final String expiresAt;

  CreatedAccount toEntity() => CreatedAccount(
    user: user.toEntity(),
    password: IssuedPassword(
      value: temporaryPassword,
      expiresAt: parseApiDateTime(expiresAt),
    ),
  );

  @override
  String toString() => 'CreatedUserDto(<hidden>)';
}

/// The `200` body of `POST /api/admin/users/{id}/temporary-password`: `{userId,
/// temporaryPassword, temporaryPasswordExpiresAt}`. [toString] hides the
/// password.
final class TemporaryPasswordDto {
  const TemporaryPasswordDto({
    required this.userId,
    required this.temporaryPassword,
    required this.expiresAt,
  });

  factory TemporaryPasswordDto.fromJson(Map<String, dynamic> json) =>
      TemporaryPasswordDto(
        userId: json['userId'] as String,
        temporaryPassword: _password(json['temporaryPassword']),
        expiresAt: json['temporaryPasswordExpiresAt'] as String,
      );

  final String userId;
  final String temporaryPassword;
  final String expiresAt;

  IssuedPassword toEntity() => IssuedPassword(
    value: temporaryPassword,
    expiresAt: parseApiDateTime(expiresAt),
  );

  @override
  String toString() => 'TemporaryPasswordDto(<hidden>)';
}

/// The `200` body of `POST /api/admin/users/{id}/sessions/revoke`:
/// `{revokedCount}`.
final class SessionsRevokedDto {
  const SessionsRevokedDto({required this.revokedCount});

  factory SessionsRevokedDto.fromJson(Map<String, dynamic> json) {
    final count = json['revokedCount'];
    if (count is! int || count < 0) {
      throw FormatException('Unexpected revokedCount', count);
    }
    return SessionsRevokedDto(revokedCount: count);
  }

  final int revokedCount;
}

String _password(Object? value) {
  if (value is! String || value.isEmpty) {
    throw const FormatException('Missing temporary password');
  }
  return value;
}
