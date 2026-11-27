import 'package:flutter/foundation.dart';

/// One login attempt. Server text: `Text` only.
@immutable
class LoginAttempt {
  const LoginAttempt({
    required this.id,
    required this.attemptedAt,
    required this.email,
    required this.succeeded,
    this.userId,
    this.ipAddress,
    this.failureReason,
  });

  final int id;
  final DateTime attemptedAt;
  final String email;
  final String? userId;
  final String? ipAddress;
  final bool succeeded;
  final String? failureReason;
}
