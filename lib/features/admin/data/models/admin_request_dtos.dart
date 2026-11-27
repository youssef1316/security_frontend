import '../../../../core/auth/role.dart';
import '../../domain/admin_rules.dart';
import '../../domain/entities/new_account_input.dart';
import '../../domain/entities/user_patch.dart';

/// The body of `POST /api/admin/users`: `{email, fullName}` plus, when they
/// are set, `role` (Student, TA or Lecturer), `universityId` and
/// `departmentId`. An empty optional value is left out (the server refuses an
/// empty university id). No id, password or active flag exists here: the
/// server sets them.
final class CreateUserRequestDto {
  const CreateUserRequestDto({
    required this.email,
    required this.fullName,
    this.role,
    this.universityId,
    this.departmentId,
  });

  factory CreateUserRequestDto.fromInput(NewAccountInput input) =>
      CreateUserRequestDto(
        email: input.email,
        fullName: input.fullName,
        role: input.marker?.apiName,
        universityId: input.universityId,
        departmentId: input.departmentId,
      );

  final String email;
  final String fullName;
  final String? role;
  final String? universityId;
  final String? departmentId;

  Map<String, Object?> toJson() => {
    'email': email,
    'fullName': fullName,
    if (role != null) 'role': role,
    if (universityId != null) 'universityId': universityId,
    if (departmentId != null) 'departmentId': departmentId,
  };
}

/// The body of `PATCH /api/admin/users/{id}`: only the keys that change, from
/// `fullName`, `universityId`, `departmentId` and `isActive`.
final class UpdateUserRequestDto {
  const UpdateUserRequestDto({
    this.fullName,
    this.universityId,
    this.departmentId,
    this.isActive,
  });

  factory UpdateUserRequestDto.fromPatch(UserPatch patch) =>
      UpdateUserRequestDto(
        fullName: patch.fullName,
        universityId: patch.universityId,
        departmentId: patch.departmentId,
        isActive: patch.isActive,
      );

  final String? fullName;
  final String? universityId;
  final String? departmentId;
  final bool? isActive;

  Map<String, Object?> toJson() => {
    if (fullName != null) 'fullName': fullName,
    if (universityId != null) 'universityId': universityId,
    if (departmentId != null) 'departmentId': departmentId,
    if (isActive != null) 'isActive': isActive,
  };
}

/// The body of `POST /api/admin/users/{id}/roles`: exactly `{role}` with the
/// API name. Only CourseDirector, StudentsAdmin and SystemAdmin can be sent.
final class AssignRoleRequestDto {
  AssignRoleRequestDto({required Role role})
    : role = isAssignable(role)
          ? role.apiName
          : throw ArgumentError.value(role, 'role', 'Not assignable here');

  final String role;

  Map<String, Object?> toJson() => {'role': role};
}
