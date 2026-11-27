import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/auth/auth_providers.dart';
import '../../features/auth/auth_strings.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../error/failure.dart';
import '../error/result.dart';
import '../network/api_client.dart';
import '../network/session_events.dart';
import 'app_restart.dart';
import 'session_state.dart';
import 'visibility_listener.dart';

part 'session_controller.g.dart';

/// A state to start with (after a logout restart) so the new scope makes no
/// network call. Null means: load `GET /api/me`.
@Riverpod(keepAlive: true)
SessionState? initialSession(Ref ref) => null;

/// The one source of truth for "who is using this tab" (FD2, FD3, FD13).
///
/// It implements [SessionEvents]: the network layer reads it lazily, so there
/// is no provider cycle. Everything here is memory only.
@Riverpod(keepAlive: true)
class SessionController extends _$SessionController implements SessionEvents {
  /// One visibility change makes at most one `GET /api/me`.
  static const Duration visibilityDebounce = Duration(milliseconds: 300);

  /// Set once the app was restarted: this scope is about to be replaced and
  /// must not change anything any more.
  bool _ended = false;

  /// A logout is running: a `401` on it is not an expiry (APP_FLOW 4.5).
  bool _loggingOut = false;

  bool _checking = false;
  Timer? _visibilityTimer;
  void Function()? _removeVisibilityListener;

  bool get _gone => _ended || !ref.mounted;

  @override
  SessionState build() {
    ref.onDispose(() {
      _ended = true;
      _visibilityTimer?.cancel();
      _removeVisibilityListener?.call();
      _removeVisibilityListener = null;
    });
    _removeVisibilityListener = registerVisibilityListener(tabBecameVisible);
    final initial = ref.watch(initialSessionProvider);
    if (initial != null) return initial;
    Future<void>.microtask(refresh);
    return const SessionUnknown();
  }

  /// `GET /api/me`: 200 signed in, 401 signed out, anything else keeps a
  /// signed-in user, and is "unavailable" while there is no user yet.
  Future<void> refresh() async {
    if (_gone) return;
    if (state is SessionUnavailable) state = const SessionUnknown();
    final result = await ref.read(getCurrentUserProvider)();
    if (_gone) return;
    switch (result) {
      case Ok(:final value):
        state = SessionSignedIn(value);
      case Err(failure: UnauthenticatedFailure()):
        if (state is SessionSignedIn) {
          onUnauthenticated();
        } else {
          state = const SessionSignedOut();
        }
      case Err():
        if (state is SessionUnknown) state = const SessionUnavailable();
    }
  }

  /// After a successful login.
  void signedIn(AppUser user) {
    if (_gone) return;
    state = SessionSignedIn(user);
  }

  /// POST logout (errors ignored), forget the CSRF token, then restart with a
  /// clean memory. It always clears, even when the request fails.
  Future<void> logout({String? notice}) async {
    if (_gone || _loggingOut) return;
    _loggingOut = true;
    try {
      await ref.read(logoutProvider)();
    } on Object {
      // Best effort: the client side always clears.
    }
    if (_gone) return;
    ref.read(csrfInterceptorProvider).reset();
    _restart(SessionSignedOut(notice: notice));
  }

  @override
  void onUnauthenticated() {
    if (_gone) return;
    ref.read(csrfInterceptorProvider).reset();
    if (_loggingOut) return;
    // Signed out, loading or unavailable: there is no session to end. (The
    // boot `GET /api/me` answers 401 and must not show a notice.)
    if (state is! SessionSignedIn) return;
    _restart(
      const SessionSignedOut(
        notice: AuthStrings.sessionEndedNotice,
        keepFrom: true,
      ),
    );
  }

  @override
  void onPasswordChangeRequired() {
    unawaited(refresh());
  }

  /// FD13: is the browser session still the one this tab knows? True means
  /// the request may go on. False means drop it.
  @override
  Future<bool> confirmSameUser() async {
    if (_gone) return false;
    final before = state;
    final result = await ref.read(getCurrentUserProvider)();
    if (_gone) return false;
    switch (result) {
      case Ok(:final value):
        if (before is SessionSignedIn) {
          if (before.user.id == value.id) return true;
          _restart(
            const SessionSignedOut(notice: AuthStrings.otherAccountNotice),
          );
          return false;
        }
        // Signed out here, but another tab signed in: adopt that user.
        state = SessionSignedIn(value);
        return false;
      case Err(failure: UnauthenticatedFailure()):
        if (before is SessionSignedIn) {
          onUnauthenticated();
          return false;
        }
        return true;
      case Err():
        // Cannot tell. Drop the request, keep the session. The interceptor
        // does not report a dropped request, so nothing signs the user out.
        return false;
    }
  }

  /// The tab became visible again: the same check as [confirmSameUser], the
  /// answer is not needed (a mismatch signs this tab out).
  Future<void> checkStillSameUser() async {
    if (_gone || _checking) return;
    final current = state;
    if (current is! SessionSignedIn && current is! SessionSignedOut) return;
    _checking = true;
    try {
      await confirmSameUser();
    } finally {
      _checking = false;
    }
  }

  /// Called on every `visibilitychange` to visible. Debounced.
  @visibleForTesting
  void tabBecameVisible() {
    if (_gone) return;
    _visibilityTimer?.cancel();
    _visibilityTimer = Timer(
      visibilityDebounce,
      () => unawaited(checkStillSameUser()),
    );
  }

  void _restart(SessionState next) {
    _ended = true;
    ref.read(appRestartControllerProvider).restart(next);
  }
}
