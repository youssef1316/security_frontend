import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/auth/session_controller.dart';
import '../../../../core/auth/session_state.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../auth_providers.dart';
import '../../auth_strings.dart';

part 'change_password_view_model.freezed.dart';
part 'change_password_view_model.g.dart';

@freezed
abstract class ChangePasswordState with _$ChangePasswordState {
  const factory ChangePasswordState({
    @Default(false) bool submitting,
    String? errorMessage,

    /// Server messages, keyed `currentPassword` and `newPassword`.
    Map<String, List<String>>? fieldErrors,

    /// The password was changed and the session refreshed.
    @Default(false) bool done,

    /// The change was forced (temporary password) when it started.
    @Default(false) bool wasForced,
  }) = _ChangePasswordState;
}

@riverpod
class ChangePasswordViewModel extends _$ChangePasswordViewModel {
  @override
  ChangePasswordState build() => const ChangePasswordState();

  Future<void> submit({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (state.submitting) return; // double-submit guard
    final before = ref.read(sessionControllerProvider);
    final wasForced =
        before is SessionSignedIn && before.user.mustChangePassword;
    state = state.copyWith(
      submitting: true,
      errorMessage: null,
      fieldErrors: null,
    );
    final result = await ref.read(changePasswordProvider)(
      currentPassword,
      newPassword,
    );
    if (!ref.mounted) return;
    switch (result) {
      case Err(failure: ValidationFailure(:final fieldErrors))
          when fieldErrors.isNotEmpty:
        state = state.copyWith(submitting: false, fieldErrors: fieldErrors);
      case Err(:final failure):
        state = state.copyWith(
          submitting: false,
          errorMessage: failure.userMessage,
        );
      case Ok():
        // The server cleared the flag and re-issued the session.
        await ref.read(sessionControllerProvider.notifier).refresh();
        if (!ref.mounted) return;
        final after = ref.read(sessionControllerProvider);
        if (after is SessionSignedIn && after.user.mustChangePassword) {
          state = state.copyWith(
            submitting: false,
            errorMessage: AuthStrings.passwordChangedNoRefresh,
          );
        } else {
          state = state.copyWith(
            submitting: false,
            done: true,
            wasForced: wasForced,
          );
        }
    }
  }
}
