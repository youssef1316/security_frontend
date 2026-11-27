import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/auth/session_controller.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../auth_providers.dart';
import '../../auth_strings.dart';

part 'login_view_model.freezed.dart';
part 'login_view_model.g.dart';

@freezed
abstract class LoginState with _$LoginState {
  const factory LoginState({
    @Default(false) bool submitting,

    /// True for the seconds a `429` asks the user to wait.
    @Default(false) bool blocked,
    String? errorMessage,

    /// Server messages for `email` and `password`.
    Map<String, List<String>>? fieldErrors,
  }) = _LoginState;
}

/// Signs in (FD3). The password is passed through and never kept in state.
@riverpod
class LoginViewModel extends _$LoginViewModel {
  Timer? _unblock;

  @override
  LoginState build() {
    ref.onDispose(() => _unblock?.cancel());
    return const LoginState();
  }

  Future<void> submit({required String email, required String password}) async {
    if (state.submitting || state.blocked) return; // double-submit guard
    state = state.copyWith(
      submitting: true,
      errorMessage: null,
      fieldErrors: null,
    );
    final result = await ref.read(loginProvider)(email.trim(), password);
    if (!ref.mounted) return;
    switch (result) {
      case Ok(:final value):
        ref.read(sessionControllerProvider.notifier).signedIn(value);
        state = state.copyWith(submitting: false);
      case Err(:final failure):
        state = _failed(failure);
    }
  }

  LoginState _failed(Failure failure) {
    final base = state.copyWith(submitting: false);
    switch (failure) {
      // Every credential failure gets the same text.
      case UnauthenticatedFailure():
        return base.copyWith(errorMessage: AuthStrings.invalidCredentials);
      case ValidationFailure(:final fieldErrors):
        final shown = {
          for (final key in const ['email', 'password'])
            if (fieldErrors[key]?.isNotEmpty ?? false) key: fieldErrors[key]!,
        };
        return shown.isEmpty
            ? base.copyWith(errorMessage: AuthStrings.invalidCredentials)
            : base.copyWith(fieldErrors: shown);
      case RateLimitedFailure(:final retryAfter):
        if (retryAfter != null && retryAfter > Duration.zero) {
          _unblock?.cancel();
          _unblock = Timer(retryAfter, () {
            if (ref.mounted) state = state.copyWith(blocked: false);
          });
          return base.copyWith(
            blocked: true,
            errorMessage: failure.userMessage,
          );
        }
        return base.copyWith(errorMessage: failure.userMessage);
      default:
        return base.copyWith(errorMessage: failure.userMessage);
    }
  }
}
