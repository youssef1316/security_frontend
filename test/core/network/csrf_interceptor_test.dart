import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_paths.dart';
import 'package:frontend/core/network/csrf_interceptor.dart';
import 'package:frontend/core/network/guard.dart';
import 'package:mocktail/mocktail.dart';

import 'support.dart';

const _csrf = ApiPaths.csrf;
const _header = 'X-XSRF-TOKEN';

class Harness {
  Harness(
    FutureOr<Reply> Function(Recorded r, Harness h) route, {
    bool sameUser = true,
  }) : events = MockSessionEvents() {
    when(() => events.confirmSameUser()).thenAnswer((_) async => sameUser);
    adapter = ScriptedAdapter((r) => route(r, this));
    dio = buildDio(
      baseUrl: 'http://localhost:5080',
      adapter: adapter,
      sessionEvents: () => events,
    );
    csrf = dio.interceptors.whereType<CsrfInterceptor>().single;
  }

  final MockSessionEvents events;
  late final ScriptedAdapter adapter;
  late final Dio dio;
  late final CsrfInterceptor csrf;
  int tokenCounter = 0;

  int get fetches => adapter.where('GET', _csrf).length;

  /// Answers the csrf route with `tok-1`, `tok-2`, ...
  Reply token() {
    tokenCounter++;
    return Reply(200, '{"token":"tok-$tokenCounter"}');
  }
}

class _UncloneableForm extends FormData {
  @override
  FormData clone() => throw StateError('cannot clone');
}

Reply _ok() => const Reply(200, '{"ok":true}');

void main() {
  test('GET and HEAD never carry the header and never fetch a token', () async {
    final h = Harness((r, h) => r.path == _csrf ? h.token() : _ok());
    await h.dio.get<Object?>('/api/me');
    await h.dio.head<Object?>('/api/me');
    expect(h.adapter.requests, hasLength(2));
    for (final r in h.adapter.requests) {
      expect(r.header(_header), isNull);
    }
    expect(h.fetches, 0);
  });

  test('POST, PUT, PATCH and DELETE carry the header', () async {
    final h = Harness((r, h) => r.path == _csrf ? h.token() : _ok());
    await h.dio.post<Object?>('/api/x', data: {'a': 1});
    await h.dio.put<Object?>('/api/x', data: {'a': 1});
    await h.dio.patch<Object?>('/api/x', data: {'a': 1});
    await h.dio.delete<Object?>('/api/x');
    final unsafe = h.adapter.requests.where((r) => r.path == '/api/x');
    expect(unsafe, hasLength(4));
    for (final r in unsafe) {
      expect(r.header(_header), 'tok-1', reason: r.method);
    }
    // The token is kept in memory: one fetch for all four.
    expect(h.fetches, 1);
  });

  test('the csrf route itself never gets the header', () async {
    final h = Harness((r, h) => r.path == _csrf ? h.token() : _ok());
    await h.dio.post<Object?>(_csrf);
    expect(h.adapter.requests.single.header(_header), isNull);
    expect(h.fetches, 0);
  });

  test('3 parallel POSTs cause exactly one token fetch', () async {
    final h = Harness((r, h) async {
      if (r.path == _csrf) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return h.token();
      }
      return _ok();
    });
    await Future.wait([
      h.dio.post<Object?>('/api/a'),
      h.dio.post<Object?>('/api/b'),
      h.dio.post<Object?>('/api/c'),
    ]).timeout(const Duration(seconds: 5));
    expect(h.fetches, 1);
    final posts = h.adapter.requests.where((r) => r.method == 'POST');
    expect(posts, hasLength(3));
    expect(posts.map((r) => r.header(_header)).toSet(), {'tok-1'});
  });

  test(
    '400 with an empty body: one refetch, one retry, then success',
    () async {
      var posts = 0;
      final h = Harness((r, h) {
        if (r.path == _csrf) return h.token();
        posts++;
        return posts == 1 ? const Reply(400) : _ok();
      });
      final response = await h.dio.post<Object?>('/api/x', data: {'a': 1});
      expect(response.statusCode, 200);
      expect(h.fetches, 2); // first token + the refetch
      final sent = h.adapter.where('POST', '/api/x').toList();
      expect(sent, hasLength(2));
      expect(sent[0].header(_header), 'tok-1');
      expect(sent[1].header(_header), 'tok-2');
      expect(sent[1].extra[CsrfInterceptor.retriedExtra], true);
      expect(sent[1].body, sent[0].body);
      verify(() => h.events.confirmSameUser()).called(1);
    },
  );

  test(
    'the retry also fails: the error is passed on, no third attempt',
    () async {
      final h = Harness((r, h) {
        if (r.path == _csrf) return h.token();
        return const Reply(400);
      });
      final result = await h.dio
          .post<Object?>('/api/x')
          .then<Object?>((r) => r, onError: (Object e) => e);
      expect(result, isA<DioException>());
      expect((result! as DioException).response?.statusCode, 400);
      expect(h.adapter.where('POST', '/api/x'), hasLength(2));
      expect(h.fetches, 2);
      verify(() => h.events.confirmSameUser()).called(1);
    },
  );

  test(
    'the retry fails with another status: that error is passed on',
    () async {
      var posts = 0;
      final h = Harness((r, h) {
        if (r.path == _csrf) return h.token();
        posts++;
        return posts == 1
            ? const Reply(400)
            : const Reply(403, '{"status":403}');
      });
      try {
        await h.dio.post<Object?>('/api/x');
        fail('expected an error');
      } on DioException catch (e) {
        expect(mapDioException(e), const ForbiddenFailure());
      }
      expect(h.adapter.where('POST', '/api/x'), hasLength(2));
    },
  );

  test('400 with a ProblemDetails body is not retried', () async {
    final h = Harness((r, h) {
      if (r.path == _csrf) return h.token();
      return const Reply(400, '{"status":400,"errors":{"Title":["Required"]}}');
    });
    try {
      await h.dio.post<Object?>('/api/x');
      fail('expected an error');
    } on DioException catch (e) {
      expect(mapDioException(e), isA<ValidationFailure>());
    }
    expect(h.adapter.where('POST', '/api/x'), hasLength(1));
    expect(h.fetches, 1);
    verifyNever(() => h.events.confirmSameUser());
  });

  test('a 400 on a GET is not retried', () async {
    final h = Harness((r, h) => const Reply(400));
    await expectLater(
      h.dio.get<Object?>('/api/x'),
      throwsA(isA<DioException>()),
    );
    expect(h.adapter.requests, hasLength(1));
    verifyNever(() => h.events.confirmSameUser());
  });

  test('another user: no retry and the error is marked', () async {
    final h = Harness((r, h) {
      if (r.path == _csrf) return h.token();
      return const Reply(400);
    }, sameUser: false);
    try {
      await h.dio.post<Object?>('/api/x');
      fail('expected an error');
    } on DioException catch (e) {
      expect(e.requestOptions.extra[sessionChangedExtra], true);
      expect(mapDioException(e), const UnauthenticatedFailure());
    }
    expect(h.adapter.where('POST', '/api/x'), hasLength(1));
    expect(h.fetches, 1); // only the first token, no refetch
    // confirmSameUser already handled the session: the error interceptor
    // does not report the dropped request (FD13).
    verifyNever(() => h.events.onUnauthenticated());
  });

  test('confirmSameUser throwing means no retry', () async {
    final h = Harness((r, h) {
      if (r.path == _csrf) return h.token();
      return const Reply(400);
    });
    when(() => h.events.confirmSameUser()).thenThrow(StateError('offline'));
    await expectLater(
      h.dio.post<Object?>('/api/x'),
      throwsA(isA<DioException>()),
    );
    expect(h.adapter.where('POST', '/api/x'), hasLength(1));
  });

  test('reset() forces a refetch', () async {
    final h = Harness((r, h) => r.path == _csrf ? h.token() : _ok());
    await h.dio.post<Object?>('/api/x');
    h.csrf.reset();
    await h.dio.post<Object?>('/api/x');
    expect(h.fetches, 2);
    final sent = h.adapter.where('POST', '/api/x').toList();
    expect(sent[0].header(_header), 'tok-1');
    expect(sent[1].header(_header), 'tok-2');
  });

  test('setToken() is used without a fetch', () async {
    final h = Harness((r, h) => r.path == _csrf ? h.token() : _ok());
    h.csrf.setToken('from-login');
    await h.dio.post<Object?>('/api/x');
    expect(h.fetches, 0);
    expect(h.adapter.requests.single.header(_header), 'from-login');
  });

  test('reset() during a fetch does not keep the old token', () async {
    final h = Harness((r, h) async {
      if (r.path == _csrf) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return h.token();
      }
      return _ok();
    });
    final first = h.dio.post<Object?>('/api/x');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    h.csrf.reset();
    await first;
    await h.dio.post<Object?>('/api/x');
    expect(h.fetches, 2);
  });

  test(
    'a failed token fetch rejects the request as a network failure',
    () async {
      final h = Harness((r, h) => r.path == _csrf ? const Reply(500) : _ok());
      try {
        await h.dio.post<Object?>('/api/x');
        fail('expected an error');
      } on DioException catch (e) {
        expect(mapDioException(e), const ServerFailure(null));
      }
      expect(h.adapter.where('POST', '/api/x'), isEmpty);
      // The failed fetch is not cached: the next request tries again.
      await h.dio
          .post<Object?>('/api/y')
          .then<void>((_) {}, onError: (Object _) {});
      expect(h.fetches, 2);
    },
  );

  test('an unreadable token answer is a server failure', () async {
    final h = Harness(
      (r, h) => r.path == _csrf ? const Reply(200, '{"no":1}') : _ok(),
    );
    try {
      await h.dio.post<Object?>('/api/x');
      fail('expected an error');
    } on DioException catch (e) {
      expect(mapDioException(e), const ServerFailure(null));
    }
  });

  test('a FormData body is retried with a clone', () async {
    var posts = 0;
    final h = Harness((r, h) {
      if (r.path == _csrf) return h.token();
      posts++;
      return posts == 1 ? const Reply(400) : _ok();
    });
    final form = FormData.fromMap({
      'title': 'Week 1 slides',
      'file': MultipartFile.fromBytes([72, 73], filename: 'a.txt'),
    });
    final response = await h.dio.post<Object?>('/api/upload', data: form);
    expect(response.statusCode, 200);
    final sent = h.adapter.where('POST', '/api/upload').toList();
    expect(sent, hasLength(2));
    for (final r in sent) {
      expect(r.body, contains('Week 1 slides'));
      expect(r.body, contains('filename="a.txt"'));
      expect(r.body, contains('HI'));
    }
    expect(sent[1].header(_header), 'tok-2');
  });

  test('a FormData that cannot be cloned is not retried', () async {
    final h = Harness((r, h) {
      if (r.path == _csrf) return h.token();
      return const Reply(400);
    });
    final form = _UncloneableForm()..fields.add(const MapEntry('a', 'b'));
    await expectLater(
      h.dio.post<Object?>('/api/upload', data: form),
      throwsA(isA<DioException>()),
    );
    expect(h.adapter.where('POST', '/api/upload'), hasLength(1));
    expect(h.fetches, 1);
  });

  test('a stream body is not retried', () async {
    final h = Harness((r, h) {
      if (r.path == _csrf) return h.token();
      return const Reply(400);
    });
    await expectLater(
      h.dio.post<Object?>(
        '/api/upload',
        data: Stream<List<int>>.value([1, 2]),
        options: Options(headers: {Headers.contentLengthHeader: 2}),
      ),
      throwsA(isA<DioException>()),
    );
    expect(h.adapter.where('POST', '/api/upload'), hasLength(1));
  });

  test('sessionEvents is read lazily, not at construction', () async {
    var reads = 0;
    final events = MockSessionEvents();
    when(() => events.confirmSameUser()).thenAnswer((_) async => true);
    final adapter = ScriptedAdapter((r) => const Reply(200, '{}'));
    final dio = buildDio(
      baseUrl: 'http://localhost:5080',
      adapter: adapter,
      sessionEvents: () {
        reads++;
        return events;
      },
    );
    expect(reads, 0);
    await dio.get<Object?>('/api/me');
    expect(reads, 0); // no event happened
    expect(dio.interceptors.whereType<CsrfInterceptor>(), hasLength(1));
  });
}
