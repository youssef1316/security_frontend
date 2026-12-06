import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/validators.dart';
import '../../admin_providers.dart';
import '../../admin_strings.dart';
import '../../domain/accounts_scope.dart';
import '../../domain/admin_rules.dart';
import '../../domain/entities/issued_password.dart';
import '../../domain/entities/new_account_input.dart';
import 'users_list_view_model.dart';

part 'create_account_view_model.freezed.dart';
part 'create_account_view_model.g.dart';

@freezed
abstract class CreateAccountState with _$CreateAccountState {
  const factory CreateAccountState({
    /// True from the press of Create until the answer. Create is disabled.
    @Default(false) bool submitting,
    String? emailError,
    String? fullNameError,
    String? universityIdError,
    String? departmentError,
    String? roleError,

    /// A general message (403, 429, network, server).
    String? errorMessage,
  }) = _CreateAccountState;
}

/// Creates an account (`POST /api/admin/users`). A Course Director needs a
/// department: the form checks it here, and the server answers
/// `department.required` or `department.not_found` when it disagrees.
///
/// The temporary password of the `201` answer is returned from [submit] and
/// nowhere else: this state has no field for it, so no provider keeps it. The
/// caller shows it at once in the one-time dialog and drops it.
@riverpod
class CreateAccountViewModel extends _$CreateAccountViewModel {
  @override
  CreateAccountState build({AccountsScope scope = AccountsScope.admin}) =>
      const CreateAccountState();

  /// Checks the fields (early feedback only, the server checks again) and
  /// sends them. Empty optional fields are left out of the request. Returns
  /// the new account (with its temporary password) on `201`, otherwise null.
  /// A second call while a request runs is ignored (null).
  Future<CreatedAccount?> submit({
    required String email,
    required String fullName,
    required AccountMarker? marker,
    required String universityId,
    required String? departmentId,
  }) async {
    if (state.submitting) return null;
    if (!validate(
      email: email,
      fullName: fullName,
      marker: marker,
      universityId: universityId,
      departmentId: departmentId,
    )) {
      return null;
    }
    final cleanEmail = email.trim();
    final cleanName = fullName.trim();
    final cleanUniversityId = universityId.trim();
    final input = NewAccountInput(
      email: cleanEmail,
      fullName: cleanName,
      // The Students Admin cannot choose: the server always gives Student.
      marker: scope.canChooseMarker ? marker : null,
      universityId: cleanUniversityId.isEmpty ? null : cleanUniversityId,
      departmentId: _department(departmentId),
    );
    state = const CreateAccountState(submitting: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(createUserProvider(scope: scope))(input);
      switch (result) {
        case Ok(:final value):
          if (ref.mounted) {
            state = const CreateAccountState();
            // The newest account is on page 1: start the list again there.
            ref.invalidate(usersListViewModelProvider(scope: scope));
          }
          return value;
        case Err(:final failure):
          if (ref.mounted) state = _failed(failure);
          return null;
      }
    } finally {
      link.close();
    }
  }

  /// Whether the form creates a Course Director: that choice needs a
  /// department, and hands over the department's active offerings.
  bool needsDepartment(AccountMarker? marker) =>
      scope.canChooseMarker && marker == AccountMarker.courseDirector;

  String? _department(String? id) {
    final value = id?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  /// Checks the fields (early feedback only, the server checks again) and
  /// shows the problems in the state. Returns true when nothing is wrong. The
  /// form calls it before the hand-over confirmation, so the admin is never
  /// asked to confirm a form that cannot be sent.
  bool validate({
    required String email,
    required String fullName,
    required AccountMarker? marker,
    required String universityId,
    required String? departmentId,
  }) {
    if (state.submitting) return false;
    final cleanEmail = email.trim();
    final cleanName = fullName.trim();
    final cleanUniversityId = universityId.trim();

    final emailError = Validators.email(cleanEmail);
    final nameProblem = checkFullName(cleanName);
    final fullNameError = nameProblem == null
        ? null
        : AdminStrings.textProblem(nameProblem, max: fullNameMaxLength);
    final universityProblem = cleanUniversityId.isEmpty
        ? null
        : checkUniversityId(cleanUniversityId);
    final universityIdError = universityProblem == null
        ? null
        : AdminStrings.textProblem(
            universityProblem,
            max: universityIdMaxLength,
          );
    final departmentError =
        needsDepartment(marker) && _department(departmentId) == null
        ? AdminStrings.departmentRequiredForDirector
        : null;
    if (emailError != null ||
        fullNameError != null ||
        universityIdError != null ||
        departmentError != null) {
      state = CreateAccountState(
        emailError: emailError,
        fullNameError: fullNameError,
        universityIdError: universityIdError,
        departmentError: departmentError,
      );
      return false;
    }
    return true;
  }

  /// Clears the server error of one field when the user changes that field
  /// (`email`, `fullName`, `universityId`, `department` or `role`). A field
  /// that still shows an old error would make the form refuse to send.
  void clearFieldError(String field) {
    if (state.submitting) return;
    switch (field) {
      case 'email' when state.emailError != null:
        state = state.copyWith(emailError: null);
      case 'fullName' when state.fullNameError != null:
        state = state.copyWith(fullNameError: null);
      case 'universityId' when state.universityIdError != null:
        state = state.copyWith(universityIdError: null);
      case 'department' when state.departmentError != null:
        state = state.copyWith(departmentError: null);
      case 'role' when state.roleError != null:
        state = state.copyWith(roleError: null);
    }
  }

  CreateAccountState _failed(Failure failure) {
    if (failure is ConflictFailure) {
      // A taken email or university id: the message goes under that field. A
      // `409` without a known code names both and goes under the email.
      return switch (failure.code) {
        'user.university_id_taken' => const CreateAccountState(
          universityIdError: AdminStrings.universityIdTaken,
        ),
        'user.email_taken' => const CreateAccountState(
          emailError: AdminStrings.emailTaken,
        ),
        _ => const CreateAccountState(emailError: AdminStrings.emailOrIdTaken),
      };
    }
    String? email;
    String? fullName;
    String? universityId;
    String? department;
    String? role;
    if (failure is ValidationFailure) {
      email = messageFor(failure, 'email');
      fullName = messageFor(failure, 'fullName');
      universityId = messageFor(failure, 'universityId');
      department = switch (failure.code) {
        'department.not_found' => AdminStrings.departmentNotFound,
        'department.required' => AdminStrings.departmentRequiredForDirector,
        _ => messageFor(failure, 'departmentId'),
      };
      role = messageFor(failure, 'role');
    }
    final hasField =
        email != null ||
        fullName != null ||
        universityId != null ||
        department != null ||
        role != null;
    return CreateAccountState(
      emailError: email,
      fullNameError: fullName,
      universityIdError: universityId,
      departmentError: department,
      roleError: role,
      errorMessage: hasField ? null : adminMessage(failure),
    );
  }
}
