import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/csrf_interceptor.dart';
import 'package:frontend/core/network/error_interceptor.dart';
import 'package:frontend/core/network/session_events.dart';

import 'support.dart';

void main() {
  test('buildDio sets the timeouts, JSON and 2xx-only status', () {
    final dio = buildDio(
      baseUrl: 'http://localhost:5080',
      sessionEvents: () => const NoopSessionEvents(),
    );
    expect(dio.options.baseUrl, 'http://localhost:5080');
    expect(dio.options.connectTimeout, const Duration(seconds: 10));
    expect(dio.options.receiveTimeout, const Duration(seconds: 30));
    expect(dio.options.contentType, Headers.jsonContentType);
    expect(dio.options.responseType, ResponseType.json);
    expect(dio.options.validateStatus(200), isTrue);
    expect(dio.options.validateStatus(299), isTrue);
    expect(dio.options.validateStatus(300), isFalse);
    expect(dio.options.validateStatus(400), isFalse);
    expect(dio.options.validateStatus(null), isFalse);
    // Dio adds its own content-type interceptor first; ours follow in order.
    expect(
      dio.interceptors
          .map((i) => i.runtimeType)
          .where((t) => t == CsrfInterceptor || t == ErrorInterceptor)
          .toList(),
      [CsrfInterceptor, ErrorInterceptor],
    );
  });

  test('the bare Dio has the same base URL and no interceptors', () {
    final adapter = ScriptedAdapter((r) => const Reply(200));
    final bare = buildBareDio(
      baseUrl: 'http://localhost:5080',
      adapter: adapter,
    );
    expect(bare.options.baseUrl, 'http://localhost:5080');
    expect(bare.httpClientAdapter, same(adapter));
    // Only dio's own import-time interceptor, never csrf or error.
    expect(bare.interceptors.whereType<CsrfInterceptor>(), isEmpty);
    expect(bare.interceptors.whereType<ErrorInterceptor>(), isEmpty);
  });

  test('providers build one Dio and one CSRF store', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final dio = container.read(dioProvider);
    final csrf = container.read(csrfInterceptorProvider);
    expect(container.read(dioProvider), same(dio));
    expect(dio.interceptors.whereType<CsrfInterceptor>().single, same(csrf));
    expect(container.read(sessionEventsProvider), isA<NoopSessionEvents>());
  });

  test('the no-op session events confirm the user', () async {
    const events = NoopSessionEvents();
    expect(await events.confirmSameUser(), isTrue);
    events.onUnauthenticated();
    events.onPasswordChangeRequired();
  });
}
