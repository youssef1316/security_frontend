import 'package:dio/dio.dart';

import 'api_paths.dart';
import 'guard.dart';
import 'problem_details.dart';
import 'session_events.dart';

/// Tells the session about errors it must react to, then always passes the
/// error on. It never swallows or rewrites an error.
///
/// [sessionEvents] is read lazily, at event time, to avoid a provider cycle.
class ErrorInterceptor extends Interceptor {
  ErrorInterceptor({required SessionEvents Function() sessionEvents})
    : _sessionEvents = sessionEvents;

  static const String passwordChangeRequiredCode = 'password.change_required';

  final SessionEvents Function() _sessionEvents;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final status = err.response?.statusCode;
    if (err.requestOptions.extra[sessionChangedExtra] == true) {
      // FD13: `confirmSameUser` already decided what happens to the session
      // (signed out, adopted the other user, or kept). Nothing to report.
    } else if (status == 401) {
      // A wrong password on login is a normal 401, not an expired session.
      if (err.requestOptions.uri.path != ApiPaths.login) {
        _sessionEvents().onUnauthenticated();
      }
    } else if (status == 403) {
      final problem = ProblemDetails.tryParse(err.response?.data);
      if (problem?.code == passwordChangeRequiredCode) {
        _sessionEvents().onPasswordChangeRequired();
      }
    }
    handler.next(err);
  }
}
