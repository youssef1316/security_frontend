import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/audit_entry.dart';
import '../../domain/entities/incident.dart';
import '../../domain/entities/login_attempt.dart';
import '../../domain/entities/report_queries.dart';

part 'security_dtos.freezed.dart';
part 'security_dtos.g.dart';

/// One item of `GET /api/admin/security/incidents`: `{occurredAt, type,
/// userId, email, ipAddress, correlationId, count, detail}`.
@freezed
abstract class IncidentDto with _$IncidentDto {
  const IncidentDto._();

  const factory IncidentDto({
    required String occurredAt,
    required String type,
    String? userId,
    String? email,
    String? ipAddress,
    String? correlationId,
    int? count,
    String? detail,
  }) = _IncidentDto;

  factory IncidentDto.fromJson(Map<String, dynamic> json) =>
      _$IncidentDtoFromJson(json);

  Incident toEntity() => Incident(
    occurredAt: parseApiDateTime(occurredAt),
    type: IncidentType.fromApi(type),
    userId: userId,
    email: email,
    ipAddress: ipAddress,
    correlationId: correlationId,
    count: count,
    detail: detail,
  );
}

/// One item of `GET /api/admin/security/login-attempts`: `{id, attemptedAt,
/// normalizedEmail, userId, ipAddress, succeeded, failureReason}`.
@freezed
abstract class LoginAttemptDto with _$LoginAttemptDto {
  const LoginAttemptDto._();

  const factory LoginAttemptDto({
    required int id,
    required String attemptedAt,
    required String normalizedEmail,
    required bool succeeded,
    String? userId,
    String? ipAddress,
    String? failureReason,
  }) = _LoginAttemptDto;

  factory LoginAttemptDto.fromJson(Map<String, dynamic> json) =>
      _$LoginAttemptDtoFromJson(json);

  LoginAttempt toEntity() => LoginAttempt(
    id: id,
    attemptedAt: parseApiDateTime(attemptedAt),
    email: normalizedEmail,
    succeeded: succeeded,
    userId: userId,
    ipAddress: ipAddress,
    failureReason: failureReason,
  );
}

/// One item of `GET /api/admin/security/audit-logs`: `{id, occurredAt,
/// userId, userEmail, action, entityType, entityId, ipAddress,
/// correlationId, oldValues, newValues}`. The values are JSON of any shape.
@freezed
abstract class AuditLogDto with _$AuditLogDto {
  const AuditLogDto._();

  const factory AuditLogDto({
    required int id,
    required String occurredAt,
    required String action,
    String? userId,
    String? userEmail,
    String? entityType,
    String? entityId,
    String? ipAddress,
    String? correlationId,
    Object? oldValues,
    Object? newValues,
  }) = _AuditLogDto;

  factory AuditLogDto.fromJson(Map<String, dynamic> json) =>
      _$AuditLogDtoFromJson(json);

  AuditEntry toEntity() => AuditEntry(
    id: id,
    occurredAt: parseApiDateTime(occurredAt),
    action: action,
    userId: userId,
    userEmail: userEmail,
    entityType: entityType,
    entityId: entityId,
    ipAddress: ipAddress,
    correlationId: correlationId,
    oldValues: oldValues,
    newValues: newValues,
  );
}
