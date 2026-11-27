import 'package:flutter/foundation.dart';

import 'report_queries.dart';

/// One security incident. Every text is server text: only ever shown with
/// `Text` or `SelectableText`.
@immutable
class Incident {
  const Incident({
    required this.occurredAt,
    required this.type,
    this.userId,
    this.email,
    this.ipAddress,
    this.correlationId,
    this.count,
    this.detail,
  });

  final DateTime occurredAt;

  /// Null when the server sent a type this client does not know.
  final IncidentType? type;
  final String? userId;
  final String? email;
  final String? ipAddress;
  final String? correlationId;
  final int? count;
  final String? detail;
}
