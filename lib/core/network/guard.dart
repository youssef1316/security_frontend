import 'package:dio/dio.dart';

import '../error/failure.dart';
import '../error/result.dart';
import 'problem_details.dart';

/// Marker set by `CsrfInterceptor` when a CSRF retry was dropped because the
/// signed-in user changed (FD13).
const String sessionChangedExtra = 'sessionChanged';

/// Runs [body] and turns any expected failure into an [Err]. This is the one
/// place where a `DioException` becomes a [Failure].
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Ok(await body());
  } on DioException catch (e) {
    return Err(mapDioException(e));
  } on FormatException {
    return const Err(ServerFailure(null));
  } on TypeError {
    return const Err(ServerFailure(null));
  }
}

/// Maps a `DioException` to a [Failure]. Never reads server `title`/`detail`.
Failure mapDioException(DioException e) {
  if (e.requestOptions.extra[sessionChangedExtra] == true) {
    return const UnauthenticatedFailure();
  }
  final response = e.response;
  if (response == null) {
    // A body that could not be parsed is a server problem, not a network one.
    if (e.type == DioExceptionType.unknown &&
        (e.error is FormatException || e.error is TypeError)) {
      return const ServerFailure(null);
    }
    return const NetworkFailure();
  }

  final problem = ProblemDetails.tryParse(response.data);
  final status = response.statusCode;
  final code = problem?.code;
  switch (status) {
    case 400:
      // A bare 400 (no ProblemDetails) is not a validation answer. A CSRF
      // failure that survived the one retry ends up here (APP_FLOW 11).
      if (problem == null) return ServerFailure(_correlationId(e, null));
      return ValidationFailure(problem.errors, code: code);
    case 401:
      return const UnauthenticatedFailure();
    case 403:
      return ForbiddenFailure(code: code);
    case 404:
      return NotFoundFailure(code: code);
    case 409:
      return ConflictFailure(code: code);
    case 422:
      // A business rule refused the request (for example
      // `course_director.no_department`, `assignment.weight_exceeds_total`).
      // The `code` picks a fixed message. Without a ProblemDetails body it is
      // not a rule answer, so it ends as a server failure.
      if (problem == null) return ServerFailure(_correlationId(e, null));
      return ValidationFailure(problem.errors, code: code);
    case 413:
      return const ValidationFailure({
        'file': ['File is too large (max 25 MB).'],
      }, code: 'upload.too_large');
    case 428:
      return PreconditionRequiredFailure(code: code);
    case 429:
      return RateLimitedFailure(retryAfter: _retryAfter(response.headers));
    default:
      return ServerFailure(_correlationId(e, problem));
  }
}

String? _correlationId(DioException e, ProblemDetails? problem) {
  final fromBody = problem?.correlationId;
  if (fromBody != null) return fromBody;
  return ProblemDetails.sanitizeCorrelationId(
    e.response?.headers.value('x-correlation-id'),
  );
}

Duration? _retryAfter(Headers headers) {
  final raw = headers.value('retry-after');
  if (raw == null) return null;
  final seconds = int.tryParse(raw.trim());
  if (seconds == null || seconds < 0) return null;
  return Duration(seconds: seconds);
}
