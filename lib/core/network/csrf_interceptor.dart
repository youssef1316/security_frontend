import 'dart:async';

import 'package:dio/dio.dart';

import 'api_paths.dart';
import 'guard.dart';
import 'problem_details.dart';
import 'session_events.dart';

/// Adds `X-XSRF-TOKEN` to POST, PUT, PATCH and DELETE, and retries a CSRF
/// failure once (FD4).
///
/// Design notes:
/// - A plain [Interceptor], not a `QueuedInterceptor`. A queued interceptor
///   that sends a nested request on the same `Dio` can deadlock. Token fetches
///   and the retry go through a separate [bare] Dio (same base URL and
///   adapter, no interceptors).
/// - Concurrent token fetches share one in-flight future, so N parallel POSTs
///   cause one fetch.
/// - The token lives only in a private field. It is never persisted.
/// - [sessionEvents] is read lazily, at event time, to avoid a provider cycle.
class CsrfInterceptor extends Interceptor {
  CsrfInterceptor({
    required Dio bare,
    required SessionEvents Function() sessionEvents,
  }) : _bare = bare,
       _sessionEvents = sessionEvents;

  static const String headerName = 'X-XSRF-TOKEN';
  static const String retriedExtra = 'csrfRetried';
  static const Set<String> _unsafeMethods = {'POST', 'PUT', 'PATCH', 'DELETE'};

  final Dio _bare;
  final SessionEvents Function() _sessionEvents;

  String? _token;
  Future<String>? _inFlight;
  int _generation = 0;

  /// Stores a token we already have (the login response, FD3). No fetch.
  void setToken(String token) {
    _generation++;
    _inFlight = null;
    _token = token;
  }

  /// Forgets the token: on login, logout and session expiry (it is user-bound).
  void reset() {
    _generation++;
    _inFlight = null;
    _token = null;
  }

  static bool _isUnsafe(String method) =>
      _unsafeMethods.contains(method.toUpperCase());

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isUnsafe(options.method) || options.uri.path == ApiPaths.csrf) {
      handler.next(options);
      return;
    }
    try {
      options.headers[headerName] = await _currentToken();
    } on DioException catch (e) {
      handler.reject(
        DioException(
          requestOptions: options,
          response: e.response,
          type: e.type,
          error: e.error,
          stackTrace: e.stackTrace,
        ),
      );
      return;
    } on Object catch (e, s) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          error: e,
          stackTrace: s,
        ),
      );
      return;
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final isCsrfFailure =
        _isUnsafe(options.method) &&
        err.response?.statusCode == 400 &&
        ProblemDetails.tryParse(err.response?.data) == null &&
        options.extra[retriedExtra] != true &&
        options.extra[sessionChangedExtra] != true &&
        options.data is! Stream<Object?>;
    if (!isCsrfFailure) {
      handler.next(err);
      return;
    }

    // FD13: never send this request as a different user.
    bool sameUser;
    try {
      sameUser = await _sessionEvents().confirmSameUser();
    } on Object {
      handler.next(err);
      return;
    }
    if (!sameUser) {
      options.extra[sessionChangedExtra] = true;
      handler.next(err);
      return;
    }

    final retryData = _cloneBody(options.data);
    if (retryData.failed) {
      handler.next(err);
      return;
    }

    final String token;
    try {
      token = await _refreshedToken(options.headers[headerName]);
    } on Object {
      handler.next(err);
      return;
    }

    final retryOptions = options.copyWith(
      data: retryData.value,
      headers: {...options.headers, headerName: token},
      extra: {...options.extra, retriedExtra: true},
    );
    try {
      handler.resolve(await _bare.fetch<Object?>(retryOptions));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<String> _currentToken() {
    final token = _token;
    if (token != null) return Future<String>.value(token);
    return _fetchShared();
  }

  /// A fresh token for a retry. If another request already replaced the token
  /// we used, take that one instead of fetching again.
  Future<String> _refreshedToken(Object? used) {
    final current = _token;
    if (current != null && current != used) {
      return Future<String>.value(current);
    }
    _generation++;
    _inFlight = null;
    _token = null;
    return _fetchShared();
  }

  Future<String> _fetchShared() {
    final running = _inFlight;
    if (running != null) return running;
    final generation = _generation;
    final future = _fetch().then((token) {
      if (generation == _generation) _token = token;
      return token;
    });
    _inFlight = future;
    // Clear the shared future when it completes (success or failure) unless
    // reset() or setToken() already replaced it. The error is not swallowed:
    // every awaiter of [future] still receives it.
    unawaited(
      future
          .whenComplete(() {
            if (identical(_inFlight, future)) _inFlight = null;
          })
          .then<void>((_) {}, onError: (Object _) {}),
    );
    return future;
  }

  Future<String> _fetch() async {
    final response = await _bare.get<Object?>(ApiPaths.csrf);
    final data = response.data;
    if (data is Map) {
      final token = data['token'];
      if (token is String && token.isNotEmpty) return token;
    }
    throw DioException(
      requestOptions: response.requestOptions,
      response: response,
      type: DioExceptionType.unknown,
      error: const FormatException('Unexpected CSRF response'),
    );
  }

  /// The body for the retry. A `FormData` that was already sent is cloned. A
  /// body that cannot be cloned means no retry.
  ({Object? value, bool failed}) _cloneBody(Object? data) {
    if (data is FormData) {
      try {
        return (value: data.clone(), failed: false);
      } on Object {
        return (value: null, failed: true);
      }
    }
    return (value: data, failed: false);
  }
}
