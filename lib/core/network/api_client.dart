import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../config/app_config.dart';
import 'adapter_factory.dart';
import 'csrf_interceptor.dart';
import 'error_interceptor.dart';
import 'session_events.dart';

part 'api_client.g.dart';

BaseOptions _baseOptions(String baseUrl) => BaseOptions(
  baseUrl: baseUrl,
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 30),
  contentType: Headers.jsonContentType,
  responseType: ResponseType.json,
  validateStatus: (s) => s != null && s >= 200 && s < 300,
);

/// The adapter to use: on the web with a base URL (FD1, dev only) the browser
/// adapter with `withCredentials`, otherwise [adapter] or dio's default.
HttpClientAdapter? _adapterFor(String baseUrl, HttpClientAdapter? adapter) =>
    adapter ?? (baseUrl.isEmpty ? null : createCredentialsAdapter());

/// A Dio with the same base URL and adapter and no interceptors. The
/// [CsrfInterceptor] uses it for `GET /api/auth/csrf` and for the one retry.
Dio buildBareDio({required String baseUrl, HttpClientAdapter? adapter}) {
  final dio = Dio(_baseOptions(baseUrl));
  final chosen = _adapterFor(baseUrl, adapter);
  if (chosen != null) dio.httpClientAdapter = chosen;
  return dio;
}

/// The one app Dio. Interceptor order: csrf, then error.
///
/// [sessionEvents] is read lazily by the interceptors, never at construction.
/// Pass [csrf] to share an interceptor you built (the providers do); otherwise
/// one is created with its own bare Dio.
Dio buildDio({
  required String baseUrl,
  HttpClientAdapter? adapter,
  required SessionEvents Function() sessionEvents,
  CsrfInterceptor? csrf,
}) {
  final dio = Dio(_baseOptions(baseUrl));
  final chosen = _adapterFor(baseUrl, adapter);
  if (chosen != null) dio.httpClientAdapter = chosen;
  dio.interceptors.addAll([
    csrf ??
        CsrfInterceptor(
          bare: buildBareDio(baseUrl: baseUrl, adapter: chosen),
          sessionEvents: sessionEvents,
        ),
    ErrorInterceptor(sessionEvents: sessionEvents),
  ]);
  return dio;
}

/// The CSRF store. F4 calls `reset()` on login, logout and expiry, and
/// `setToken()` after login.
@Riverpod(keepAlive: true)
CsrfInterceptor csrfInterceptor(Ref ref) {
  final bare = buildBareDio(baseUrl: AppConfig.apiBaseUrl);
  ref.onDispose(bare.close);
  return CsrfInterceptor(
    bare: bare,
    sessionEvents: () => ref.read(sessionEventsProvider),
  );
}

@Riverpod(keepAlive: true)
Dio dio(Ref ref) {
  final client = buildDio(
    baseUrl: AppConfig.apiBaseUrl,
    sessionEvents: () => ref.read(sessionEventsProvider),
    csrf: ref.watch(csrfInterceptorProvider),
  );
  ref.onDispose(client.close);
  return client;
}
