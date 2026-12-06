import '../../core/error/failure.dart';
import '../../core/error/failure_messages.dart';
import 'domain/admin_rules.dart';

/// Fixed texts of the System Admin feature. None of them comes from the
/// server. The words of academic content never appear here.
abstract final class AdminStrings {
  // Users page
  static const String usersTitle = 'Users';
  static const String createAccount = 'Create account';
  static const String searchLabel = 'Search by name, email or university ID';
  static const String noUsers = 'No users found.';
  static const String manage = 'Manage';
  static const String none = '–';
  static const String searchTooLong =
      'Use at most $userSearchMaxLength '
      'characters.';
  static const String searchControlChars =
      'The search text must not contain control characters.';

  // Status chips (the text is always visible)
  static const String active = 'Active';
  static const String deactivated = 'Deactivated';
  static const String temporaryPassword = 'Temporary password';
  static const String locked = 'Locked';
  static const String courseScope = 'this course';

  // Create account dialog
  static const String emailLabel = 'Email';
  static const String fullNameLabel = 'Full name';
  static const String roleLabel = 'Role (optional)';
  static const String createDirectorTitle = 'Create a Course Director?';
  static const String createDirectorConfirm = 'Create and hand over';
  static const String noRole = 'No role';
  static const String universityIdLabel = 'University ID (optional)';
  static const String universityIdHelp =
      'Letters, digits, dot, underscore and hyphen. Up to '
      '$universityIdMaxLength characters.';
  static const String departmentLabel = 'Department (optional)';
  static const String departmentRequiredLabel = 'Department';
  static const String departmentRequired = 'Choose a department.';
  static const String noDepartment = 'No department';
  static const String departmentsFailed = 'Departments could not be loaded.';
  static const String retry = 'Try again';
  static const String create = 'Create';
  static const String creating = 'Creating…';
  static const String cancel = 'Cancel';
  static const String accountCreated = 'Account created.';
  static const String loading = 'Loading';

  // One-time temporary password (create and reset share it)
  static const String temporaryPasswordTitle = 'Temporary password';
  static const String temporaryPasswordExplanation =
      'Give this password to the user through a secure channel. They must '
      'change it at first sign-in. It expires in $temporaryPasswordHours '
      'hours.';

  // Field errors
  static const String emailTaken = 'This email is already used.';
  static const String universityIdTaken = 'This university ID is already used.';
  static const String emailOrIdTaken =
      'This email or university id is already used.';
  static const String nameTooLong =
      'The name must have at most $fullNameMaxLength characters.';
  static const String controlChars =
      'This must not contain control characters.';
  static const String universityIdTooLong =
      'The university ID must have at most $universityIdMaxLength characters.';
  static const String universityIdChars =
      'Use letters, digits, dot, underscore and hyphen only.';
  static const String universityIdCannotClear =
      'A university ID cannot be removed. Enter a new one.';
  static const String departmentNotFound = 'This department was not found.';

  // User page
  static const String userTitle = 'User';
  static const String backToUsers = 'All users';
  static const String profileTitle = 'Profile';
  static const String save = 'Save changes';
  static const String saving = 'Saving…';
  static const String profileSaved = 'Profile saved.';
  static const String noChanges = 'There are no changes to save.';
  static const String departmentUnknown = 'Department not in the list';
  static const String createdLabel = 'Created';
  static const String viewAccessReport = 'View access report';

  // Account status
  static const String statusTitle = 'Account status';
  static const String deactivate = 'Deactivate';
  static const String activate = 'Activate';
  static const String deactivateTitle = 'Deactivate this account?';
  static const String activateTitle = 'Activate this account?';
  static const String activateMessage = 'The user will be able to sign in.';
  static const String deactivateWarning = 'This ends all their sessions.';
  static const String resetPassword = 'Reset temporary password';
  static const String resetTitle = 'Reset temporary password?';
  static const String resetMessage =
      'Their current password stops working and all their sessions end.';
  static const String resetConfirm = 'Reset password';
  static const String forceLogout = 'Force logout';
  static const String forceLogoutTitle = 'End all sessions?';
  static const String forceLogoutMessage =
      'The user is signed out on every device.';
  static const String forceLogoutConfirm = 'End sessions';
  static const String selfResetNote =
      'You cannot reset your own temporary password. Ask another System '
      'Admin, or change it on your account page.';
  static const String activated = 'Account activated.';

  // Delete account
  static const String deleteAccount = 'Delete account';
  static const String deleteTitle = 'Delete this account?';
  static const String deleteConfirm = 'Delete account';
  static const String accountDeleted = 'Account deleted.';
  static const String deleteCannotUndo =
      'This cannot be undone. Their roles and sessions end, and the email '
      'and university ID can never be used again. Their records and audit '
      'history stay.';
  static const String userNotFound =
      'This user was not found. They may already be deleted.';
  static const String deleteDirectsOfferings =
      'This user is still the course director of active offerings. Hand '
      'them over to another course director first.';
  static const String lastAdminDelete =
      'You cannot delete the last active System Admin.';
  static const String departmentRequiredForDirector =
      'A Course Director needs a department. Choose one.';
  static const String deactivatedNotice = 'Account deactivated.';

  // Privileged roles
  static const String rolesTitle = 'Privileged roles';
  static const String rolesNote =
      'Student and TA roles, and roles held on one course, are managed by '
      'course directors and the students admin. A Course Director can also '
      'be a Lecturer.';
  static const String otherRoles = 'Other roles (read only)';
  static const String noOtherRoles = 'None.';
  static const String noPrivilegedRoles = 'No privileged role is assigned.';
  static const String assignRole = 'Assign a role';
  static const String assign = 'Assign';
  static const String remove = 'Remove';
  static const String assignTitle = 'Assign this role?';
  static const String removeTitle = 'Remove this role?';
  static const String removeMessage = 'Their sessions end right away.';
  static const String removeLecturerWarning =
      'This also ends all their Lecturer assignments on courses.';
  static const String courseDirectorHandoverWarning =
      'Active offerings of this department (the ones that have not ended) '
      'will be handed over to this user. The current course director of '
      'the department will lose them.';
  static const String courseDirectorDepartmentNote =
      'The user\'s department is set to the department you choose.';
  static const String createDirectorWarning =
      'Active offerings of this department (the ones that have not ended) '
      'will be handed over to this new director. The current course director '
      'of the department will lose them.';
  static const String roleAssigned = 'Role assigned.';
  static const String roleRemoved = 'Role removed.';

  // Failures that have a text of their own here
  static const String lastAdminDeactivate =
      'You cannot deactivate the last active System Admin.';
  static const String lastAdminRemove =
      'You cannot remove the last active System Admin.';
  static const String lastAdminRemoveSelf =
      'You cannot remove your own System Admin role: you are the last active '
      'System Admin.';
  static const String roleAlreadyAssigned = 'This user already has this role.';
  static const String roleAssignConflict =
      'This user already has this role, or is deactivated.';
  static const String courseDirectorEnrolledStudent =
      'This user is enrolled as a student on an active offering of this '
      'department, so they cannot become its course director.';
  static const String roleNotHeld = 'This user does not have this role.';
  static const String roleNotAssignable =
      'Only Course Director, Lecturer, Students Admin and System Admin can be '
      'assigned or removed here.';
  static const String roleNotFound = 'This role was not found.';

  /// "1 session ended." or "3 sessions ended."
  static String sessionsEnded(int count) =>
      '$count ${count == 1 ? 'session' : 'sessions'} ended.';

  static String deactivateMessage(String name) =>
      'Deactivate $name? $deactivateWarning';

  static String assignMessage(String name, String role) =>
      'Give $name the role $role?';

  static String removeRoleMessage(String name, String role) =>
      'Remove the role $role from $name? $removeMessage';

  static String removeLecturerMessage(String name) =>
      'Remove the role Lecturer from $name? $removeLecturerWarning '
      '$removeMessage';

  static String deleteMessage(String name) =>
      'Delete the account of $name? $deleteCannotUndo';

  /// [department] is server text: only ever shown with `Text`.
  static String createDirectorMessage(String name, String department) =>
      'Create $name as Course Director of $department? '
      '$createDirectorWarning';

  static String textProblem(TextProblem problem, {required int max}) =>
      switch (problem) {
        TextProblem.empty => 'This field is required.',
        TextProblem.tooLong => 'Use at most $max characters.',
        TextProblem.controlCharacter => controlChars,
        TextProblem.badCharacters => universityIdChars,
      };
}

/// The fixed message of a failed System Admin action. The codes of this
/// feature have texts of their own; `user.self_reset` and `user.inactive` use
/// the core messages, and any other failure its generic message. Never server
/// text.
///
/// [self] is true when the action is about the signed-in user (it changes the
/// last-System-Admin wording). [conflict] replaces the generic text of a `409`
/// without a known code (for example "already held, or deactivated").
///
/// [deleting] is true for the delete-account action: it gives the delete
/// wording to the last-System-Admin and not-found answers.
String adminMessage(
  Failure failure, {
  bool self = false,
  String? conflict,
  bool deleting = false,
}) {
  switch (failure) {
    case ConflictFailure(:final code):
      switch (code) {
        case 'user.email_taken':
          return AdminStrings.emailTaken;
        case 'user.university_id_taken':
          return AdminStrings.universityIdTaken;
        case 'user.conflict':
          return AdminStrings.emailOrIdTaken;
        case 'user.last_system_admin':
          return AdminStrings.lastAdminDeactivate;
        case 'role.last_system_admin':
          if (deleting) return AdminStrings.lastAdminDelete;
          return self
              ? AdminStrings.lastAdminRemoveSelf
              : AdminStrings.lastAdminRemove;
        case 'user.directs_active_offerings':
          return AdminStrings.deleteDirectsOfferings;
        case 'role.already_assigned':
          return AdminStrings.roleAlreadyAssigned;
        case 'course_director.enrolled_student':
          return AdminStrings.courseDirectorEnrolledStudent;
      }
      if (conflict != null && !codeMessages.containsKey(code)) return conflict;
    case NotFoundFailure(:final code):
      switch (code) {
        case 'user.not_found' when deleting:
          return AdminStrings.userNotFound;
        case 'role.not_assigned':
          return AdminStrings.roleNotHeld;
        case 'role.not_found':
          return AdminStrings.roleNotFound;
      }
    case ValidationFailure(:final code):
      switch (code) {
        case 'role.not_assignable':
          return AdminStrings.roleNotAssignable;
        case 'department.not_found':
          return AdminStrings.departmentNotFound;
        case 'department.required':
          return AdminStrings.departmentRequiredForDirector;
      }
    default:
      break;
  }
  return failure.userMessage;
}
