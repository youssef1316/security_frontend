import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/auth/session_controller.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../admin_providers.dart';
import '../../domain/accounts_scope.dart';
import '../../admin_strings.dart';
import '../../domain/admin_rules.dart';
import '../../domain/entities/admin_user.dart';
import '../../domain/entities/user_patch.dart';
import 'user_actions_support.dart';
import 'user_detail_view_model.dart';
import 'users_list_view_model.dart';

part 'user_profile_view_model.freezed.dart';
part 'user_profile_view_model.g.dart';

@freezed
abstract class UserProfileState with _$UserProfileState {
  const factory UserProfileState({
    /// True from the press of Save until the answer. Save is disabled.
    @Default(false) bool submitting,
    String? fullNameError,
    String? universityIdError,
    String? departmentError,

    /// A general message (nothing to save, 404, 429, network, server).
    String? errorMessage,
  }) = _UserProfileState;
}

/// Edits the profile of one user (`PATCH /api/admin/users/{id}`). Only the
/// fields that changed are sent. The server cannot clear a value, so a
/// university id or department that is set can only be replaced.
@riverpod
class UserProfileViewModel extends _$UserProfileViewModel {
  @override
  UserProfileState build(
    String userId, {
    AccountsScope scope = AccountsScope.admin,
  }) => const UserProfileState();

  /// Checks the fields (early feedback only) and sends the changed ones.
  /// Returns true when the profile was saved. A second call while a save runs
  /// is ignored.
  Future<bool> save(
    AdminUser current, {
    required String fullName,
    required String universityId,
    required String? departmentId,
  }) async {
    if (state.submitting) return false;
    final name = fullName.trim();
    final university = universityId.trim();

    final nameProblem = checkFullName(name);
    final fullNameError = nameProblem == null
        ? null
        : AdminStrings.textProblem(nameProblem, max: fullNameMaxLength);
    String? universityError;
    if (university.isEmpty) {
      if (current.universityId != null) {
        universityError = AdminStrings.universityIdCannotClear;
      }
    } else {
      final problem = checkUniversityId(university);
      if (problem != null) {
        universityError = AdminStrings.textProblem(
          problem,
          max: universityIdMaxLength,
        );
      }
    }
    if (fullNameError != null || universityError != null) {
      state = UserProfileState(
        fullNameError: fullNameError,
        universityIdError: universityError,
      );
      return false;
    }

    final patch = UserPatch(
      fullName: name != current.fullName ? name : null,
      universityId: university.isNotEmpty && university != current.universityId
          ? university
          : null,
      departmentId: departmentId != null && departmentId != current.departmentId
          ? departmentId
          : null,
    );
    if (patch.isEmpty) {
      state = const UserProfileState(errorMessage: AdminStrings.noChanges);
      return false;
    }

    state = const UserProfileState(submitting: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(updateUserProvider(scope: scope))(
        userId,
        patch,
      );
      if (!ref.mounted) return result is Ok<void>;
      switch (result) {
        case Ok():
          state = const UserProfileState();
          _afterChange();
          return true;
        case Err(:final failure):
          state = _failed(failure);
          if (failure is NotFoundFailure) _afterChange();
          return false;
      }
    } finally {
      link.close();
    }
  }

  /// Clears the server error of one field (`fullName`, `universityId` or
  /// `department`) when the user changes that field.
  void clearFieldError(String field) {
    if (state.submitting) return;
    switch (field) {
      case 'fullName' when state.fullNameError != null:
        state = state.copyWith(fullNameError: null);
      case 'universityId' when state.universityIdError != null:
        state = state.copyWith(universityIdError: null);
      case 'department' when state.departmentError != null:
        state = state.copyWith(departmentError: null);
    }
    if (state.errorMessage != null) state = state.copyWith(errorMessage: null);
  }

  void _afterChange() {
    final detail = userDetailViewModelProvider(userId, scope: scope);
    if (ref.exists(detail)) unawaited(ref.read(detail.notifier).reload());
    final list = usersListViewModelProvider(scope: scope);
    if (ref.exists(list)) unawaited(ref.read(list.notifier).reload());
    // The user's own name is shown in the menus: load it again.
    if (isSelf(ref, userId)) {
      unawaited(ref.read(sessionControllerProvider.notifier).refresh());
    }
  }

  UserProfileState _failed(Failure failure) {
    if (failure is ConflictFailure) {
      return switch (failure.code) {
        'user.university_id_taken' => const UserProfileState(
          universityIdError: AdminStrings.universityIdTaken,
        ),
        _ => UserProfileState(errorMessage: adminMessage(failure)),
      };
    }
    String? fullName;
    String? universityId;
    String? department;
    if (failure is ValidationFailure) {
      fullName = messageFor(failure, 'fullName');
      universityId = messageFor(failure, 'universityId');
      department = failure.code == 'department.not_found'
          ? AdminStrings.departmentNotFound
          : messageFor(failure, 'departmentId');
    }
    final hasField =
        fullName != null || universityId != null || department != null;
    return UserProfileState(
      fullNameError: fullName,
      universityIdError: universityId,
      departmentError: department,
      errorMessage: hasField ? null : adminMessage(failure),
    );
  }
}
