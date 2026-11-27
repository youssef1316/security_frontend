import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/auth/session_controller.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../account_providers.dart';
import '../../domain/entities/user_session.dart';

part 'my_sessions_view_model.g.dart';

/// The user's active sessions, with revoke.
@riverpod
class MySessionsViewModel extends _$MySessionsViewModel {
  final Set<String> _revoking = {};

  @override
  Future<List<UserSession>> build() async {
    final result = await ref.watch(listMySessionsProvider)();
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  /// Revokes one session. Returns an error message, or null on success.
  ///
  /// The current session is not deleted here: it runs the logout flow
  /// (APP_FLOW 4.9), which revokes it and clears this tab. A failure reloads
  /// the list (for example a `404` for a session that is already gone).
  Future<String?> revoke(UserSession session) async {
    if (session.isCurrent) {
      await ref.read(sessionControllerProvider.notifier).logout();
      return null;
    }
    if (!_revoking.add(session.id)) return null; // double-tap guard
    try {
      final result = await ref.read(revokeSessionProvider)(session.id);
      if (!ref.mounted) return null;
      switch (result) {
        case Ok():
          ref.invalidateSelf();
          return null;
        case Err(:final failure):
          ref.invalidateSelf();
          return failure.userMessage;
      }
    } finally {
      _revoking.remove(session.id);
    }
  }
}
