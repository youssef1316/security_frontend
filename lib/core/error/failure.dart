/// Every way a call can fail, as plain values. Pure Dart: no dio, no Flutter.
///
/// Failures carry only what the UI needs to pick a fixed message: a status
/// class, an optional server `code`, field errors or a correlation id. Server
/// `title`/`detail` text is never kept (see `failure_messages.dart`).
sealed class Failure {
  const Failure();
}

/// No response at all: offline, timeout, connection refused, cancelled.
final class NetworkFailure extends Failure {
  const NetworkFailure();

  @override
  bool operator ==(Object other) => other is NetworkFailure;

  @override
  int get hashCode => (NetworkFailure).hashCode;

  @override
  String toString() => 'NetworkFailure()';
}

/// 401, or a tab that was signed out because another account signed in (FD13).
final class UnauthenticatedFailure extends Failure {
  const UnauthenticatedFailure();

  @override
  bool operator ==(Object other) => other is UnauthenticatedFailure;

  @override
  int get hashCode => (UnauthenticatedFailure).hashCode;

  @override
  String toString() => 'UnauthenticatedFailure()';
}

/// 403. `code` is for example `password.change_required`.
final class ForbiddenFailure extends Failure {
  const ForbiddenFailure({this.code});

  final String? code;

  @override
  bool operator ==(Object other) =>
      other is ForbiddenFailure && other.code == code;

  @override
  int get hashCode => Object.hash(ForbiddenFailure, code);

  @override
  String toString() => 'ForbiddenFailure(code: $code)';
}

/// 404. `code` is for example `student.target_not_found`.
final class NotFoundFailure extends Failure {
  const NotFoundFailure({this.code});

  final String? code;

  @override
  bool operator ==(Object other) =>
      other is NotFoundFailure && other.code == code;

  @override
  int get hashCode => Object.hash(NotFoundFailure, code);

  @override
  String toString() => 'NotFoundFailure(code: $code)';
}

/// 409. `code` is for example `grade.version_conflict`.
final class ConflictFailure extends Failure {
  const ConflictFailure({this.code});

  final String? code;

  @override
  bool operator ==(Object other) =>
      other is ConflictFailure && other.code == code;

  @override
  int get hashCode => Object.hash(ConflictFailure, code);

  @override
  String toString() => 'ConflictFailure(code: $code)';
}

/// 429. `retryAfter` comes from the `Retry-After` header when it is readable.
final class RateLimitedFailure extends Failure {
  const RateLimitedFailure({this.retryAfter});

  final Duration? retryAfter;

  @override
  bool operator ==(Object other) =>
      other is RateLimitedFailure && other.retryAfter == retryAfter;

  @override
  int get hashCode => Object.hash(RateLimitedFailure, retryAfter);

  @override
  String toString() => 'RateLimitedFailure(retryAfter: $retryAfter)';
}

/// 400 or 422 with a ProblemDetails body, and 413 (as a `file` field error).
/// A 422 carries a business-rule `code` (for example
/// `assignment.weight_exceeds_total`).
/// Field keys are camelCase, for example `newPassword`.
final class ValidationFailure extends Failure {
  const ValidationFailure(this.fieldErrors, {this.code});

  final Map<String, List<String>> fieldErrors;
  final String? code;

  @override
  bool operator ==(Object other) =>
      other is ValidationFailure &&
      other.code == code &&
      _sameFieldErrors(other.fieldErrors, fieldErrors);

  @override
  int get hashCode => Object.hash(
    ValidationFailure,
    code,
    Object.hashAllUnordered(
      fieldErrors.entries.map(
        (e) => Object.hash(e.key, Object.hashAll(e.value)),
      ),
    ),
  );

  @override
  String toString() => 'ValidationFailure($fieldErrors, code: $code)';
}

/// 428: a required precondition header (`If-Match`) is missing.
final class PreconditionRequiredFailure extends Failure {
  const PreconditionRequiredFailure({this.code});

  final String? code;

  @override
  bool operator ==(Object other) =>
      other is PreconditionRequiredFailure && other.code == code;

  @override
  int get hashCode => Object.hash(PreconditionRequiredFailure, code);

  @override
  String toString() => 'PreconditionRequiredFailure(code: $code)';
}

/// 5xx, an unreadable body, or anything unexpected.
final class ServerFailure extends Failure {
  const ServerFailure(this.correlationId);

  final String? correlationId;

  @override
  bool operator ==(Object other) =>
      other is ServerFailure && other.correlationId == correlationId;

  @override
  int get hashCode => Object.hash(ServerFailure, correlationId);

  @override
  String toString() => 'ServerFailure(correlationId: $correlationId)';
}

bool _sameFieldErrors(
  Map<String, List<String>> a,
  Map<String, List<String>> b,
) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    final other = b[entry.key];
    if (other == null || other.length != entry.value.length) return false;
    for (var i = 0; i < other.length; i++) {
      if (other[i] != entry.value[i]) return false;
    }
  }
  return true;
}
