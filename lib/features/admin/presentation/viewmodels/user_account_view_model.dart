import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/auth/session_controller.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../admin_providers.dart';
import '../../admin_strings.dart';
import '../../domain/admin_rules.dart';
import '../../domain/entities/issued_password.dart';
import '../../domain/entities/user_patch.dart';
import 'user_actions_support.dart';
import 'user_detail_view_model.dart';
import 'users_list_view_model.dart';

part 'user_account_view_model.freezed.dart';
part 'user_account_view_model.g.dart';

@freezed
abstract class UserAccountState with _$UserAccountState {
  const factory UserAccountState({
    /// True from the confirm until the answer. Every action waits.
    @Default(false) bool busy,

    /// A fixed message when the action failed.
    String? errorMessage,

    /// A fixed message when the action worked ("Account deactivated.",
    /// "3 sessions ended."). It never contains a password.
    String? notice,

    /// Counts finished actions, so that the same message twice in a row is
    /// still a change.
    @Default(0) int finished,
  }) = _UserAccountState;
}

/// The account actions of one user on the detail page: activate, deactivate,
/// assign and remove a privileged role, reset the temporary password and force
/// logout. One request runs at a time: a second action while one runs is
/// ignored.
///
/// A temporary password is only the return value of [resetPassword]. This
/// state has no field for it.
///
/// After a successful change the user page and the list load again, and a
/// change to the signed-in user's own account loads the session again (their
/// roles, or an ended session, may have changed).
@riverpod
class UserAccountViewModel extends _$UserAccountViewModel {
  @override
  UserAccountState build(String userId) => const UserAccountState();

  bool get _self => isSelf(ref, userId);

  /// Activates or deactivates the account (`PATCH {isActive}`).
  Future<void> setActive(bool active) async {
    await _run<void>(
      () => ref.read(updateUserProvider)(userId, UserPatch(isActive: active)),
      notice: (_) =>
          active ? AdminStrings.activated : AdminStrings.deactivatedNotice,
    );
  }

  /// Assigns CourseDirector, StudentsAdmin or SystemAdmin. Another role is
  /// refused here and never sent.
  Future<void> assignRole(Role role) async {
    if (state.busy) return;
    if (!isAssignable(role)) {
      _refuse(AdminStrings.roleNotAssignable);
      return;
    }
    await _run<void>(
      () => ref.read(assignRoleProvider)(userId, role),
      notice: (_) => AdminStrings.roleAssigned,
      conflict: AdminStrings.roleAssignConflict,
    );
  }

  /// Removes CourseDirector, StudentsAdmin or SystemAdmin.
  Future<void> revokeRole(Role role) async {
    if (state.busy) return;
    if (!isAssignable(role)) {
      _refuse(AdminStrings.roleNotAssignable);
      return;
    }
    await _run<void>(
      () => ref.read(revokeRoleProvider)(userId, role),
      notice: (_) => AdminStrings.roleRemoved,
    );
  }

  /// Issues a new temporary password. It is returned here once and is not
  /// kept: the caller shows it at once in the one-time dialog and drops it.
  /// Returns null when the reset did not happen (your own account, a failure,
  /// or another action running).
  Future<IssuedPassword?> resetPassword() async {
    if (state.busy) return null;
    if (_self) {
      // The button is hidden for your own account; the server says 409 too.
      _refuse(codeMessages['user.self_reset']!);
      return null;
    }
    final result = await _run<IssuedPassword>(
      () => ref.read(resetTemporaryPasswordProvider)(userId),
    );
    return switch (result) {
      Ok(:final value) => value,
      _ => null,
    };
  }

  /// Ends every session of the user. The notice is "N sessions ended."
  Future<void> forceLogout() async {
    await _run<int>(
      () => ref.read(revokeUserSessionsProvider)(userId),
      notice: AdminStrings.sessionsEnded,
    );
  }

  void _refuse(String message) {
    state = UserAccountState(
      errorMessage: message,
      finished: state.finished + 1,
    );
  }

  Future<Result<T>?> _run<T>(
    Future<Result<T>> Function() call, {
    String Function(T value)? notice,
    String? conflict,
  }) async {
    if (state.busy) return null;
    state = UserAccountState(busy: true, finished: state.finished);
    final link = ref.keepAlive();
    try {
      final self = _self;
      final result = await call();
      if (!ref.mounted) return result;
      switch (result) {
        case Ok(:final value):
          state = UserAccountState(
            notice: notice?.call(value),
            finished: state.finished + 1,
          );
          _afterChange(self);
        case Err(:final failure):
          state = UserAccountState(
            errorMessage: adminMessage(failure, self: self, conflict: conflict),
            finished: state.finished + 1,
          );
          // The user may be gone or changed by someone else: load it again.
          if (failure is NotFoundFailure || failure is ConflictFailure) {
            _afterChange(false);
          }
      }
      return result;
    } finally {
      link.close();
    }
  }

  void _afterChange(bool self) {
    final detail = userDetailViewModelProvider(userId);
    if (ref.exists(detail)) unawaited(ref.read(detail.notifier).reload());
    final list = usersListViewModelProvider;
    if (ref.exists(list)) unawaited(ref.read(list.notifier).reload());
    if (self) unawaited(ref.read(sessionControllerProvider.notifier).refresh());
  }
}
