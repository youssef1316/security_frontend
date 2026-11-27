import 'package:freezed_annotation/freezed_annotation.dart';

part 'role_assignment_dto.freezed.dart';
part 'role_assignment_dto.g.dart';

/// `{role, scopeType: "global"|"course", scopeId}`. `scopeId` is the offering
/// id for course roles, null for global ones.
@freezed
abstract class RoleAssignmentDto with _$RoleAssignmentDto {
  const factory RoleAssignmentDto({
    required String role,
    required String scopeType,
    String? scopeId,
  }) = _RoleAssignmentDto;

  factory RoleAssignmentDto.fromJson(Map<String, dynamic> json) =>
      _$RoleAssignmentDtoFromJson(json);
}
