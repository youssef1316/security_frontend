import 'package:flutter/foundation.dart';

import '../../features/auth/domain/entities/app_user.dart';

/// Who is using this tab (FD2, FD13). Memory only.
@immutable
sealed class SessionState {
  const SessionState();
}

/// `GET /api/me` has not answered yet: the splash shows.
final class SessionUnknown extends SessionState {
  const SessionUnknown();

  @override
  bool operator ==(Object other) => other is SessionUnknown;

  @override
  int get hashCode => (SessionUnknown).hashCode;
}

/// The first `GET /api/me` failed with a network or 5xx error. This is NOT
/// signed out: the splash shows "Cannot reach the server" with a Retry.
final class SessionUnavailable extends SessionState {
  const SessionUnavailable();

  @override
  bool operator ==(Object other) => other is SessionUnavailable;

  @override
  int get hashCode => (SessionUnavailable).hashCode;
}

/// No valid session. [notice] is shown on the login page. [keepFrom] says
/// whether the guard may add `?from=` (only after an expiry, never after a
/// deliberate logout).
final class SessionSignedOut extends SessionState {
  const SessionSignedOut({this.notice, this.keepFrom = false});

  final String? notice;
  final bool keepFrom;

  @override
  bool operator ==(Object other) =>
      other is SessionSignedOut &&
      other.notice == notice &&
      other.keepFrom == keepFrom;

  @override
  int get hashCode => Object.hash(SessionSignedOut, notice, keepFrom);
}

final class SessionSignedIn extends SessionState {
  const SessionSignedIn(this.user);

  final AppUser user;

  @override
  bool operator ==(Object other) =>
      other is SessionSignedIn && other.user == user;

  @override
  int get hashCode => Object.hash(SessionSignedIn, user);
}
