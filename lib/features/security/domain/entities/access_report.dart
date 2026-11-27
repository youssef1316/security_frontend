import 'package:flutter/foundation.dart';

/// A role assignment that overlaps the report window. Server text: `Text`
/// only.
@immutable
class AccessRole {
  const AccessRole({
    required this.role,
    required this.scope,
    required this.validFrom,
    required this.isCurrent,
    this.offeringId,
    this.courseCode,
    this.academicYear,
    this.term,
    this.validUntil,
    this.assignedByEmail,
  });

  final String role;
  final String scope;
  final String? offeringId;
  final String? courseCode;
  final String? academicYear;
  final String? term;
  final DateTime validFrom;
  final DateTime? validUntil;
  final bool isCurrent;
  final String? assignedByEmail;
}

@immutable
class AccessSession {
  const AccessSession({
    required this.createdAt,
    required this.lastSeenAt,
    this.ipAddress,
    this.revokedAt,
  });

  final DateTime createdAt;
  final DateTime lastSeenAt;
  final String? ipAddress;
  final DateTime? revokedAt;
}

@immutable
class AccessLoginAttempt {
  const AccessLoginAttempt({
    required this.attemptedAt,
    required this.succeeded,
    this.ipAddress,
    this.failureReason,
  });

  final DateTime attemptedAt;
  final String? ipAddress;
  final bool succeeded;
  final String? failureReason;
}

/// An audit row the user wrote: what happened and to which record, never the
/// values.
@immutable
class AccessAction {
  const AccessAction({
    required this.occurredAt,
    required this.action,
    this.entityType,
    this.entityId,
    this.ipAddress,
    this.correlationId,
  });

  final DateTime occurredAt;
  final String action;
  final String? entityType;
  final String? entityId;
  final String? ipAddress;
  final String? correlationId;
}

/// The access report of one user: the exact totals inside the window and
/// the newest rows of each section.
@immutable
class AccessUserReport {
  const AccessUserReport({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.isActive,
    required this.roles,
    required this.sessionsTotal,
    required this.sessions,
    required this.loginsSucceeded,
    required this.loginsFailed,
    required this.logins,
    required this.actionsTotal,
    required this.actions,
    required this.accessDeniedCount,
  });

  final String userId;
  final String email;
  final String fullName;
  final bool isActive;
  final List<AccessRole> roles;
  final int sessionsTotal;
  final List<AccessSession> sessions;
  final int loginsSucceeded;
  final int loginsFailed;
  final List<AccessLoginAttempt> logins;
  final int actionsTotal;
  final List<AccessAction> actions;
  final int accessDeniedCount;
}
