import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/access_report.dart';

part 'access_report_dtos.freezed.dart';
part 'access_report_dtos.g.dart';

/// A role of `roles`: `{role, scope, offeringId, courseCode, academicYear,
/// term, validFrom, validUntil, isCurrent, assignedBy, assignedByEmail}`.
@freezed
abstract class AccessRoleDto with _$AccessRoleDto {
  const AccessRoleDto._();

  const factory AccessRoleDto({
    required String role,
    required String scope,
    required String validFrom,
    required bool isCurrent,
    String? offeringId,
    String? courseCode,
    String? academicYear,
    String? term,
    String? validUntil,
    String? assignedBy,
    String? assignedByEmail,
  }) = _AccessRoleDto;

  factory AccessRoleDto.fromJson(Map<String, dynamic> json) =>
      _$AccessRoleDtoFromJson(json);

  AccessRole toEntity() => AccessRole(
    role: role,
    scope: scope,
    offeringId: offeringId,
    courseCode: courseCode,
    academicYear: academicYear,
    term: term,
    validFrom: parseApiDateTime(validFrom),
    validUntil: validUntil == null ? null : parseApiDateTime(validUntil!),
    isCurrent: isCurrent,
    assignedByEmail: assignedByEmail,
  );
}

/// A session row: `{createdAt, lastSeenAt, ipAddress, revokedAt}`.
@freezed
abstract class AccessSessionDto with _$AccessSessionDto {
  const AccessSessionDto._();

  const factory AccessSessionDto({
    required String createdAt,
    required String lastSeenAt,
    String? ipAddress,
    String? revokedAt,
  }) = _AccessSessionDto;

  factory AccessSessionDto.fromJson(Map<String, dynamic> json) =>
      _$AccessSessionDtoFromJson(json);

  AccessSession toEntity() => AccessSession(
    createdAt: parseApiDateTime(createdAt),
    lastSeenAt: parseApiDateTime(lastSeenAt),
    ipAddress: ipAddress,
    revokedAt: revokedAt == null ? null : parseApiDateTime(revokedAt!),
  );
}

/// `sessions`: `{total, items}`.
@freezed
abstract class AccessSessionsDto with _$AccessSessionsDto {
  const factory AccessSessionsDto({
    required int total,
    @Default(<AccessSessionDto>[]) List<AccessSessionDto> items,
  }) = _AccessSessionsDto;

  factory AccessSessionsDto.fromJson(Map<String, dynamic> json) =>
      _$AccessSessionsDtoFromJson(json);
}

/// A login attempt row: `{attemptedAt, ipAddress, succeeded, failureReason}`.
@freezed
abstract class AccessLoginAttemptDto with _$AccessLoginAttemptDto {
  const AccessLoginAttemptDto._();

  const factory AccessLoginAttemptDto({
    required String attemptedAt,
    required bool succeeded,
    String? ipAddress,
    String? failureReason,
  }) = _AccessLoginAttemptDto;

  factory AccessLoginAttemptDto.fromJson(Map<String, dynamic> json) =>
      _$AccessLoginAttemptDtoFromJson(json);

  AccessLoginAttempt toEntity() => AccessLoginAttempt(
    attemptedAt: parseApiDateTime(attemptedAt),
    succeeded: succeeded,
    ipAddress: ipAddress,
    failureReason: failureReason,
  );
}

/// `loginAttempts`: `{succeeded, failed, items}`.
@freezed
abstract class AccessLoginsDto with _$AccessLoginsDto {
  const factory AccessLoginsDto({
    required int succeeded,
    required int failed,
    @Default(<AccessLoginAttemptDto>[]) List<AccessLoginAttemptDto> items,
  }) = _AccessLoginsDto;

  factory AccessLoginsDto.fromJson(Map<String, dynamic> json) =>
      _$AccessLoginsDtoFromJson(json);
}

/// A privileged action row: `{occurredAt, action, entityType, entityId,
/// ipAddress, correlationId}`. There are no old or new values.
@freezed
abstract class AccessActionDto with _$AccessActionDto {
  const AccessActionDto._();

  const factory AccessActionDto({
    required String occurredAt,
    required String action,
    String? entityType,
    String? entityId,
    String? ipAddress,
    String? correlationId,
  }) = _AccessActionDto;

  factory AccessActionDto.fromJson(Map<String, dynamic> json) =>
      _$AccessActionDtoFromJson(json);

  AccessAction toEntity() => AccessAction(
    occurredAt: parseApiDateTime(occurredAt),
    action: action,
    entityType: entityType,
    entityId: entityId,
    ipAddress: ipAddress,
    correlationId: correlationId,
  );
}

/// `privilegedActions`: `{total, items}` (the newest 25).
@freezed
abstract class AccessActionsDto with _$AccessActionsDto {
  const factory AccessActionsDto({
    required int total,
    @Default(<AccessActionDto>[]) List<AccessActionDto> items,
  }) = _AccessActionsDto;

  factory AccessActionsDto.fromJson(Map<String, dynamic> json) =>
      _$AccessActionsDtoFromJson(json);
}

/// One item of `GET /api/admin/reports/access`: one user with `roles`,
/// `sessions`, `loginAttempts`, `privilegedActions` and `accessDeniedCount`.
@freezed
abstract class AccessUserReportDto with _$AccessUserReportDto {
  const AccessUserReportDto._();

  const factory AccessUserReportDto({
    required String userId,
    required String email,
    required String fullName,
    required bool isActive,
    required AccessSessionsDto sessions,
    required AccessLoginsDto loginAttempts,
    required AccessActionsDto privilegedActions,
    required int accessDeniedCount,
    @Default(<AccessRoleDto>[]) List<AccessRoleDto> roles,
  }) = _AccessUserReportDto;

  factory AccessUserReportDto.fromJson(Map<String, dynamic> json) =>
      _$AccessUserReportDtoFromJson(json);

  AccessUserReport toEntity() => AccessUserReport(
    userId: userId,
    email: email,
    fullName: fullName,
    isActive: isActive,
    roles: List.unmodifiable(roles.map((r) => r.toEntity())),
    sessionsTotal: sessions.total,
    sessions: List.unmodifiable(sessions.items.map((s) => s.toEntity())),
    loginsSucceeded: loginAttempts.succeeded,
    loginsFailed: loginAttempts.failed,
    logins: List.unmodifiable(loginAttempts.items.map((l) => l.toEntity())),
    actionsTotal: privilegedActions.total,
    actions: List.unmodifiable(
      privilegedActions.items.map((a) => a.toEntity()),
    ),
    accessDeniedCount: accessDeniedCount,
  );
}
