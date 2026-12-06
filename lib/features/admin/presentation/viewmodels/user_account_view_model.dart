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
import '../../domain/accounts_scope.dart';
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

    /// A message for the department field of the "assign Course Director"
    /// dialog (none chosen, or the server refused the department).
    String? departmentError,

    /// A fixed message when the action worked ("Account deactivated.",
    /// "3 sessions ended."). It never contains a password.
    String? notice,

    /// Counts finished actions, so that the same message twice in a row is
    /// still a change.
    @Default(0) int finished,
  }) = _UserAccountState;
}

/// The account actions of one user on the detail page: activate, deactivate,
/// assign and remove a privileged role, delete the account, reset the
/// temporary password and force logout. One request runs at a time: a second action while one runs is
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
  UserAccountState build(
    String userId, {
    AccountsScope scope = AccountsScope.admin,
  }) => const UserAccountState();

  bool get _self => isSelf(ref, userId);

  /// Activates or deactivates the account (`PATCH {isActive}`).
  Future<void> setActive(bool active) async {
    await _run<void>(
      () => ref.read(updateUserProvider(scope: scope))(
        userId,
        UserPatch(isActive: active),
      ),
      notice: (_) =>
          active ? AdminStrings.activated : AdminStrings.deactivatedNotice,
    );
  }

  /// Assigns CourseDirector, Lecturer, StudentsAdmin or SystemAdmin. Another
  /// role is refused here and never sent.
  ///
  /// A CourseDirector needs a [departmentId] (the server sets the user's
  /// department and hands the department's active offerings over). The other
  /// roles never send one: it is dropped here. Returns true when the role was
  /// assigned.
  Future<bool> assignRole(Role role, {String? departmentId}) async {
    if (state.busy) return false;
    if (!scope.canManageRoles || !isAssignable(role)) {
      _refuse(AdminStrings.roleNotAssignable);
      return false;
    }
    final isDirector = role == Role.courseDirector;
    final department = departmentId?.trim();
    if (isDirector && (department == null || department.isEmpty)) {
      state = UserAccountState(
        departmentError: AdminStrings.departmentRequired,
        finished: state.finished + 1,
      );
      return false;
    }
    final result = await _run<void>(
      () => ref.read(assignRoleProvider)(
        userId,
        role,
        departmentId: isDirector ? department : null,
      ),
      notice: (_) => AdminStrings.roleAssigned,
      conflict: AdminStrings.roleAssignConflict,
      fieldError: isDirector ? _departmentError : null,
    );
    return result is Ok<void>;
  }

  /// Clears the department error of the assign dialog when the admin picks
  /// another department.
  void clearDepartmentError() {
    if (state.busy) return;
    if (state.departmentError != null || state.errorMessage != null) {
      state = UserAccountState(finished: state.finished);
    }
  }

  /// `400` on `departmentId` (or `department.not_found`) belongs under the
  /// department field.
  static String? _departmentError(Failure failure) {
    if (failure is! ValidationFailure) return null;
    if (failure.code == 'department.not_found') {
      return AdminStrings.departmentNotFound;
    }
    return messageFor(failure, 'departmentId');
  }

  /// Removes CourseDirector, Lecturer, StudentsAdmin or SystemAdmin. Removing
  /// Lecturer also ends the user's Lecturer assignments on courses (the
  /// server does that).
  Future<void> revokeRole(Role role) async {
    if (state.busy) return;
    if (!scope.canManageRoles || !isAssignable(role)) {
      _refuse(AdminStrings.roleNotAssignable);
      return;
    }
    await _run<void>(
      () => ref.read(revokeRoleProvider)(userId, role),
      notice: (_) => AdminStrings.roleRemoved,
    );
  }

  /// Deletes the account (`DELETE /api/admin/users/{id}`, soft delete). Your
  /// own account and the Students Admin scope are refused here and never sent.
  /// On success the users list is built again and the page is not (the user
  /// is gone): the caller goes back to the list. Returns true when the
  /// account was deleted.
  Future<bool> deleteAccount() async {
    if (state.busy) return false;
    if (!scope.canDeleteAccounts) {
      _refuse(forbiddenMessage);
      return false;
    }
    if (_self) {
      // The button is hidden for your own account; the server says 409 too.
      _refuse(codeMessages['user.delete_self']!);
      return false;
    }
    final result = await _run<void>(
      () => ref.read(deleteUserProvider)(userId),
      notice: (_) => AdminStrings.accountDeleted,
      deleting: true,
    );
    return result is Ok<void>;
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
      () => ref.read(resetTemporaryPasswordProvider(scope: scope))(userId),
    );
    return switch (result) {
      Ok(:final value) => value,
      _ => null,
    };
  }

  /// Ends every session of the user. The notice is "N sessions ended."
  Future<void> forceLogout() async {
    await _run<int>(
      () => ref.read(revokeUserSessionsProvider(scope: scope))(userId),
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
    String? Function(Failure failure)? fieldError,
    bool deleting = false,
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
          if (deleting) {
            _afterDelete();
          } else {
            _afterChange(self);
          }
        case Err(:final failure):
          final field = fieldError?.call(failure);
          state = UserAccountState(
            errorMessage: field == null
                ? adminMessage(
                    failure,
                    self: self,
                    conflict: conflict,
                    deleting: deleting,
                  )
                : null,
            departmentError: field,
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

  /// The user is gone: only the list loads again. The detail page is left
  /// alone, as it would answer "not found" until the caller has navigated.
  void _afterDelete() {
    ref.invalidate(usersListViewModelProvider(scope: scope));
  }

  void _afterChange(bool self) {
    final detail = userDetailViewModelProvider(userId, scope: scope);
    if (ref.exists(detail)) unawaited(ref.read(detail.notifier).reload());
    final list = usersListViewModelProvider(scope: scope);
    if (ref.exists(list)) unawaited(ref.read(list.notifier).reload());
    if (self) unawaited(ref.read(sessionControllerProvider.notifier).refresh());
  }
}
