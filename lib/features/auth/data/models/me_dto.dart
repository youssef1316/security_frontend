import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/auth/role.dart';
import '../../domain/entities/app_user.dart';
import 'role_assignment_dto.dart';

part 'me_dto.freezed.dart';
part 'me_dto.g.dart';

/// `GET /api/me` and the `user` of the login response. `departmentId` and
/// `departmentName` are the user's own department (null when there is none).
@freezed
abstract class MeDto with _$MeDto {
  const MeDto._();

  const factory MeDto({
    required String id,
    required String email,
    required String fullName,
    @Default(<RoleAssignmentDto>[]) List<RoleAssignmentDto> roles,
    @Default(false) bool mustChangePassword,
    String? departmentId,
    String? departmentName,
  }) = _MeDto;

  factory MeDto.fromJson(Map<String, dynamic> json) => _$MeDtoFromJson(json);

  /// FD7: `global` goes to the global roles, `course` with a scope id to the
  /// offering roles. Anything unknown is ignored, never guessed.
  AppUser toEntity() {
    final global = <Role>{};
    final offering = <OfferingRole>[];
    for (final assignment in roles) {
      final role = Role.fromApi(assignment.role);
      if (role == null) continue;
      switch (assignment.scopeType) {
        case 'global':
          global.add(role);
        case 'course':
          final scopeId = assignment.scopeId;
          if (scopeId != null && scopeId.isNotEmpty) {
            offering.add(OfferingRole(scopeId, role));
          }
      }
    }
    return AppUser(
      id: id,
      email: email,
      fullName: fullName,
      globalRoles: global,
      offeringRoles: List.unmodifiable(offering),
      mustChangePassword: mustChangePassword,
      departmentId: departmentId,
      departmentName: departmentName,
    );
  }
}
