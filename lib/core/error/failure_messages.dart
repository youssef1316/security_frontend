import 'failure.dart';

/// The only place that turns a [Failure] into text (guidelines section 14,
/// APP_FLOW section 11). Messages are fixed strings. Server `title` and
/// `detail` text is never used. An unknown code falls back to the generic
/// message for its status.
const String networkMessage =
    'Cannot reach the server. Check your connection and try again.';
const String unauthenticatedMessage =
    'Your session has ended. Please sign in again.';
const String forbiddenMessage = 'You do not have permission to do this.';
const String notFoundMessage =
    'This item was not found or you do not have access to it.';
const String conflictMessage =
    'This record was changed by someone else. Reload and try again.';
const String rateLimitedMessage =
    'Too many attempts. Please wait a minute and try again.';
const String validationMessage = 'Please check the highlighted fields.';
const String preconditionRequiredMessage = 'Reload and try again.';
const String serverMessage = 'Something went wrong.';

/// Code-specific messages. Keys are the ProblemDetails `code` values.
const Map<String, String> codeMessages = {
  // Auth and account
  'auth.invalid_credentials': 'Invalid email or password.',
  'password.change_required':
      'You must change your temporary password before you continue.',
  // Grades
  'grade.version_conflict':
      'This grade was changed by someone else. Reload and try again.',
  'grade.published_locked':
      'This grade is already published and can no longer be changed here.',
  'grade.already_published': 'This grade is already published.',
  'grade.not_published': 'Only published grades can be edited.',
  'grade.if_match_required': 'Reload and try again.',
  'grade.ungraded_submissions':
      'Some submissions have no grade yet. Grade every submission, then '
      'publish all.',
  // Course Director
  'course_director.no_department':
      'You have no department, so you cannot create a course. Ask a System '
      'Admin to set your department.',
  // Assignments
  'assignment.weight_exceeds_total':
      'The graded weights of this offering would be more than 100%.',
  // Staff and enrolments
  'staff.self_grading':
      'This person is a student of this offering and cannot also be staff.',
  'enrolment.self_grading':
      'This person is staff on this offering and cannot also be a student of it.',
  'enrolment.exists': 'This student already has an enrolment in this offering.',
  'enrolment.invalid_transition': 'This status change is not allowed.',
  'enrolment.student_not_eligible':
      'This student is not eligible (inactive or no longer a student).',
  'student.target_not_found': 'This person cannot be enrolled.',
  // Users
  'user.self_reset':
      'You cannot reset your own temporary password. Ask another System '
      'Admin, or change it on your account page.',
  'user.inactive': 'This user is deactivated. Activate the user first.',
  'user.delete_self': 'You cannot delete your own account.',
  // Reports
  'report.too_large':
      'The report is too large. Choose a shorter date range or a filter.',
  // Uploads
  'upload.file_required': 'Choose a file.',
  'upload.extension_not_allowed': 'This file type is not allowed.',
  'upload.double_extension': 'This file name is not allowed.',
  'upload.empty': 'The file is empty.',
  'upload.signature_mismatch': 'The file content does not match its type.',
  'upload.text_invalid': 'The text file is not valid text.',
  'upload.single_file_only': 'Send one file only.',
  'upload.too_large': 'The file is too large (maximum 25 MB).',
};

extension FailureMessage on Failure {
  /// A fixed, user-facing message. Never contains server text.
  String get userMessage => switch (this) {
    NetworkFailure() => networkMessage,
    UnauthenticatedFailure() => unauthenticatedMessage,
    ForbiddenFailure(:final code) => _byCode(code) ?? forbiddenMessage,
    NotFoundFailure(:final code) => _byCode(code) ?? notFoundMessage,
    ConflictFailure(:final code) => _byCode(code) ?? conflictMessage,
    RateLimitedFailure(:final retryAfter) => _rateLimited(retryAfter),
    ValidationFailure(:final code) => _byCode(code) ?? validationMessage,
    PreconditionRequiredFailure(:final code) =>
      _byCode(code) ?? preconditionRequiredMessage,
    ServerFailure(:final correlationId) =>
      correlationId == null || correlationId.isEmpty
          ? serverMessage
          : 'Something went wrong. Reference: $correlationId',
  };
}

/// The message to show under one form field, or null when there is none.
///
/// For a [ValidationFailure] with a known code (for example `upload.*`) the
/// fixed code message wins. Otherwise the first server message for that field
/// is used. Other failures give null: show [FailureMessage.userMessage] instead.
String? messageFor(Failure failure, String field) {
  if (failure is! ValidationFailure) return null;
  final byCode = _byCode(failure.code);
  if (byCode != null &&
      field == 'file' &&
      failure.code!.startsWith('upload.')) {
    return byCode;
  }
  final messages = failure.fieldErrors[field];
  if (messages == null || messages.isEmpty) return null;
  return messages.first;
}

String? _byCode(String? code) => code == null ? null : codeMessages[code];

String _rateLimited(Duration? wait) {
  if (wait == null || wait <= Duration.zero) return rateLimitedMessage;
  final seconds = wait.inSeconds < 1 ? 1 : wait.inSeconds;
  if (seconds < 60) {
    return 'Too many attempts. Please wait $seconds '
        '${seconds == 1 ? 'second' : 'seconds'} and try again.';
  }
  final minutes = (seconds / 60).ceil();
  return 'Too many attempts. Please wait $minutes '
      '${minutes == 1 ? 'minute' : 'minutes'} and try again.';
}
