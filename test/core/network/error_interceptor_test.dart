import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_paths.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:mocktail/mocktail.dart';

import 'support.dart';

void main() {
  late MockSessionEvents events;
  late Dio dio;
  late DioAdapter adapter;

  setUp(() {
    events = MockSessionEvents();
    dio = buildDio(
      baseUrl: 'http://localhost:5080',
      sessionEvents: () => events,
    );
    adapter = DioAdapter(dio: dio);
    adapter.onGet(ApiPaths.csrf, (s) => s.reply(200, {'token': 't'}));
  });

  Future<void> swallow(Future<Object?> call) =>
      call.then<void>((_) {}, onError: (Object _) {});

  test('401 on a normal path tells the session', () async {
    adapter.onGet('/api/me', (s) => s.reply(401, {'status': 401}));
    await swallow(dio.get<Object?>('/api/me'));
    verify(() => events.onUnauthenticated()).called(1);
    verifyNever(() => events.onPasswordChangeRequired());
  });

  test('401 on the login path does not tell the session', () async {
    adapter.onPost(ApiPaths.login, (s) => s.reply(401, {'status': 401}));
    await expectLater(
      dio.post<Object?>(ApiPaths.login, data: {'email': 'a', 'password': 'b'}),
      throwsA(isA<DioException>()),
    );
    verifyNever(() => events.onUnauthenticated());
  });

  test('403 password.change_required tells the session', () async {
    adapter.onGet(
      '/api/courses',
      (s) => s.reply(403, {'status': 403, 'code': 'password.change_required'}),
    );
    await swallow(dio.get<Object?>('/api/courses'));
    verify(() => events.onPasswordChangeRequired()).called(1);
    verifyNever(() => events.onUnauthenticated());
  });

  test('another 403 does nothing', () async {
    adapter.onGet(
      '/api/courses',
      (s) => s.reply(403, {'status': 403, 'code': 'something.else'}),
    );
    adapter.onGet('/api/plain', (s) => s.reply(403, ''));
    await swallow(dio.get<Object?>('/api/courses'));
    await swallow(dio.get<Object?>('/api/plain'));
    verifyNever(() => events.onPasswordChangeRequired());
    verifyNever(() => events.onUnauthenticated());
  });

  test('other errors do nothing and are passed on', () async {
    adapter.onGet('/api/x', (s) => s.reply(500, {'status': 500}));
    await expectLater(
      dio.get<Object?>('/api/x'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          500,
        ),
      ),
    );
    verifyZeroInteractions(events);
  });

  test('the error is always passed on', () async {
    adapter.onGet('/api/me', (s) => s.reply(401, {'status': 401}));
    await expectLater(
      dio.get<Object?>('/api/me'),
      throwsA(isA<DioException>()),
    );
  });

  test('interceptors are ordered csrf then error', () {
    final names = dio.interceptors.map((i) => i.runtimeType.toString());
    expect(names.toList(), contains('CsrfInterceptor'));
    expect(
      names.toList().indexOf('CsrfInterceptor'),
      lessThan(names.toList().indexOf('ErrorInterceptor')),
    );
  });
}
