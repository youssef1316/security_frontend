import 'package:flutter/foundation.dart';

/// One audit log row. [oldValues] and [newValues] are plain JSON values (a
/// map, a list, a string, a number, a bool) or null. The server blanks them
/// for every `grade.*` row, and this client never adds anything. Server text:
/// `Text` or `SelectableText` only.
@immutable
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.occurredAt,
    required this.action,
    this.userId,
    this.userEmail,
    this.entityType,
    this.entityId,
    this.ipAddress,
    this.correlationId,
    this.oldValues,
    this.newValues,
  });

  final int id;
  final DateTime occurredAt;
  final String action;
  final String? userId;
  final String? userEmail;
  final String? entityType;
  final String? entityId;
  final String? ipAddress;
  final String? correlationId;
  final Object? oldValues;
  final Object? newValues;
}
