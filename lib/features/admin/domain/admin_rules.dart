import '../../../core/auth/role.dart';

/// Limits of the System Admin user screens (backend `User` constants,
/// `FieldRules`, `ListUsersQueryValidator`).
const int emailMaxLength = 256;
const int fullNameMaxLength = 200;
const int universityIdMaxLength = 20;

/// The longest `q` the user list accepts.
const int userSearchMaxLength = 100;

/// The page size of the user list.
const int usersPageSize = 20;

/// How long the user search waits after the last key.
const Duration userSearchDebounceDuration = Duration(milliseconds: 350);

/// How long a temporary password stays valid (backend `TemporaryPasswordPolicy`,
/// D61). Only used for the text of the one-time dialog; the exact expiry comes
/// from the server.
const int temporaryPasswordHours = 72;

/// Letters, digits and `. _ -` (backend `FieldRules.UniversityId`).
final RegExp _universityIdPattern = RegExp(r'^[A-Za-z0-9._-]+$');

/// The only roles `POST` and `DELETE /api/admin/users/{id}/roles` accept
/// (backend `AdminRoles.Assignable`). Student and TA are managed by the course
/// directors and the students admin. A Course Director may hold Lecturer too.
const List<Role> assignableRoles = [
  Role.courseDirector,
  Role.lecturer,
  Role.studentsAdmin,
  Role.systemAdmin,
];

bool isAssignable(Role role) => assignableRoles.contains(role);

/// Why a name or id cannot be sent, or null when it can. These checks are
/// early feedback only: the server checks again.
enum TextProblem { empty, tooLong, controlCharacter, badCharacters }

/// .NET `char.IsControl`: U+0000 to U+001F and U+007F to U+009F.
bool hasControlCharacter(String text) =>
    text.runes.any((r) => r <= 0x1F || (r >= 0x7F && r <= 0x9F));

/// The full name: required, at most [fullNameMaxLength], no control character.
TextProblem? checkFullName(String text) {
  final value = text.trim();
  if (value.isEmpty) return TextProblem.empty;
  if (value.length > fullNameMaxLength) return TextProblem.tooLong;
  if (hasControlCharacter(value)) return TextProblem.controlCharacter;
  return null;
}

/// The university id: at most [universityIdMaxLength], letters, digits and
/// `. _ -`. An empty value is [TextProblem.empty] (the caller decides whether
/// that is allowed).
TextProblem? checkUniversityId(String text) {
  final value = text.trim();
  if (value.isEmpty) return TextProblem.empty;
  if (value.length > universityIdMaxLength) return TextProblem.tooLong;
  if (!_universityIdPattern.hasMatch(value)) return TextProblem.badCharacters;
  return null;
}

/// The search text: at most [userSearchMaxLength], no control character. Empty
/// is fine.
TextProblem? checkUserQuery(String text) {
  if (hasControlCharacter(text)) return TextProblem.controlCharacter;
  if (text.length > userSearchMaxLength) return TextProblem.tooLong;
  return null;
}
