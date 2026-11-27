import 'package:flutter/foundation.dart';

/// One active session of the signed-in user. Never has the cookie key.
@immutable
class UserSession {
  const UserSession({
    required this.id,
    required this.createdAt,
    required this.lastSeenAt,
    required this.expiresAt,
    required this.isCurrent,
    this.ipAddress,
    this.userAgent,
  });

  final String id;
  final String? ipAddress;
  final String? userAgent;
  final DateTime createdAt;
  final DateTime lastSeenAt;
  final DateTime expiresAt;
  final bool isCurrent;

  @override
  bool operator ==(Object other) =>
      other is UserSession &&
      other.id == id &&
      other.ipAddress == ipAddress &&
      other.userAgent == userAgent &&
      other.createdAt == createdAt &&
      other.lastSeenAt == lastSeenAt &&
      other.expiresAt == expiresAt &&
      other.isCurrent == isCurrent;

  @override
  int get hashCode => Object.hash(
    id,
    ipAddress,
    userAgent,
    createdAt,
    lastSeenAt,
    expiresAt,
    isCurrent,
  );
}
