import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/failure_messages.dart';

void main() {
  const all = <Failure>[
    NetworkFailure(),
    UnauthenticatedFailure(),
    ForbiddenFailure(),
    NotFoundFailure(),
    ConflictFailure(),
    RateLimitedFailure(),
    ValidationFailure({}),
    PreconditionRequiredFailure(),
    ServerFailure(null),
    ServerFailure('abc-123'),
  ];

  test('every failure gives a non-empty fixed message', () {
    for (final failure in all) {
      expect(failure.userMessage, isNotEmpty, reason: '$failure');
    }
  });

  test('the semester and grading rule codes have their own messages', () {
    expect(
      const ValidationFailure(
        {},
        code: 'course_director.no_department',
      ).userMessage,
      contains('no department'),
    );
    expect(
      const ValidationFailure(
        {},
        code: 'assignment.weight_exceeds_total',
      ).userMessage,
      'The graded weights of this offering would be more than 100%.',
    );
    expect(
      const ConflictFailure(code: 'grade.ungraded_submissions').userMessage,
      contains('no grade yet'),
    );
    // An unknown code still falls back to the generic message.
    expect(
      const ConflictFailure(code: 'something.new').userMessage,
      conflictMessage,
    );
  });

  test('generic messages match the docs', () {
    expect(
      const NetworkFailure().userMessage,
      'Cannot reach the server. Check your connection and try again.',
    );
    expect(
      const UnauthenticatedFailure().userMessage,
      'Your session has ended. Please sign in again.',
    );
    expect(
      const ForbiddenFailure().userMessage,
      'You do not have permission to do this.',
    );
    expect(
      const NotFoundFailure().userMessage,
      'This item was not found or you do not have access to it.',
    );
    expect(
      const ConflictFailure().userMessage,
      'This record was changed by someone else. Reload and try again.',
    );
    expect(
      const RateLimitedFailure().userMessage,
      'Too many attempts. Please wait a minute and try again.',
    );
    expect(
      const ValidationFailure({}).userMessage,
      'Please check the highlighted fields.',
    );
    expect(
      const PreconditionRequiredFailure().userMessage,
      'Reload and try again.',
    );
  });

  test('server failure shows the reference only when there is one', () {
    expect(
      const ServerFailure('abc-123').userMessage,
      'Something went wrong. Reference: abc-123',
    );
    expect(const ServerFailure(null).userMessage, 'Something went wrong.');
    expect(const ServerFailure('').userMessage, 'Something went wrong.');
  });

  test('rate limit uses the wait time when known', () {
    expect(
      const RateLimitedFailure(retryAfter: Duration(seconds: 1)).userMessage,
      'Too many attempts. Please wait 1 second and try again.',
    );
    expect(
      const RateLimitedFailure(retryAfter: Duration(seconds: 30)).userMessage,
      'Too many attempts. Please wait 30 seconds and try again.',
    );
    expect(
      const RateLimitedFailure(retryAfter: Duration(seconds: 61)).userMessage,
      'Too many attempts. Please wait 2 minutes and try again.',
    );
    expect(
      const RateLimitedFailure(retryAfter: Duration.zero).userMessage,
      rateLimitedMessage,
    );
  });

  test('known codes give their specific message', () {
    expect(
      const ConflictFailure(code: 'grade.version_conflict').userMessage,
      'This grade was changed by someone else. Reload and try again.',
    );
    expect(
      const ConflictFailure(code: 'grade.published_locked').userMessage,
      'This grade is already published and can no longer be changed here.',
    );
    expect(
      const NotFoundFailure(code: 'student.target_not_found').userMessage,
      'This person cannot be enrolled.',
    );
    expect(
      const ForbiddenFailure(code: 'password.change_required').userMessage,
      isNot(forbiddenMessage),
    );
    expect(
      const PreconditionRequiredFailure(
        code: 'grade.if_match_required',
      ).userMessage,
      'Reload and try again.',
    );
    expect(
      const ValidationFailure({}, code: 'report.too_large').userMessage,
      'The report is too large. Choose a shorter date range or a filter.',
    );
  });

  test('every documented code has a message', () {
    const codes = [
      'grade.version_conflict',
      'grade.published_locked',
      'grade.already_published',
      'grade.not_published',
      'grade.if_match_required',
      'enrolment.self_grading',
      'enrolment.exists',
      'enrolment.invalid_transition',
      'enrolment.student_not_eligible',
      'student.target_not_found',
      'staff.self_grading',
      'user.self_reset',
      'user.delete_self',
      'user.inactive',
      'password.change_required',
      'report.too_large',
      'upload.file_required',
      'upload.extension_not_allowed',
      'upload.double_extension',
      'upload.empty',
      'upload.signature_mismatch',
      'upload.text_invalid',
      'upload.single_file_only',
      'upload.too_large',
    ];
    for (final code in codes) {
      expect(codeMessages[code], isNotNull, reason: code);
      expect(codeMessages[code], isNotEmpty, reason: code);
    }
  });

  test('upload codes come out as the fixed messages', () {
    expect(
      const ValidationFailure({
        'file': ['x'],
      }, code: 'upload.empty').userMessage,
      'The file is empty.',
    );
    expect(
      const ValidationFailure({
        'file': ['x'],
      }, code: 'upload.too_large').userMessage,
      'The file is too large (maximum 25 MB).',
    );
  });

  test('an unknown code falls back to the generic message of its status', () {
    expect(
      const ConflictFailure(code: 'something.new').userMessage,
      conflictMessage,
    );
    expect(
      const ForbiddenFailure(code: 'something.new').userMessage,
      forbiddenMessage,
    );
    expect(
      const NotFoundFailure(code: 'something.new').userMessage,
      notFoundMessage,
    );
    expect(
      const ValidationFailure({}, code: 'something.new').userMessage,
      validationMessage,
    );
    expect(
      const PreconditionRequiredFailure(code: 'something.new').userMessage,
      preconditionRequiredMessage,
    );
  });

  test('the message never contains server title text', () {
    // A failure has no place to hold a title, and a code that looks like
    // markup is not echoed either.
    const hostile = '<script>alert(1)</script>';
    final failures = <Failure>[
      const ForbiddenFailure(code: hostile),
      const NotFoundFailure(code: hostile),
      const ConflictFailure(code: hostile),
      const ValidationFailure({}, code: hostile),
      const PreconditionRequiredFailure(code: hostile),
    ];
    for (final failure in failures) {
      expect(failure.userMessage, isNot(contains('<script>')));
      expect(failure.userMessage, isNot(contains('alert')));
    }
  });

  group('messageFor', () {
    test('returns the first message of the field', () {
      const failure = ValidationFailure({
        'newPassword': ['Too short', 'Too weak'],
      });
      expect(messageFor(failure, 'newPassword'), 'Too short');
      expect(messageFor(failure, 'email'), isNull);
    });

    test('an upload code wins for the file field', () {
      const failure = ValidationFailure({
        'file': ['raw server text'],
      }, code: 'upload.signature_mismatch');
      expect(
        messageFor(failure, 'file'),
        'The file content does not match its type.',
      );
    });

    test('is null for other failures', () {
      expect(messageFor(const NetworkFailure(), 'file'), isNull);
      expect(messageFor(const ConflictFailure(), 'file'), isNull);
    });
  });
}
