import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/network/guard.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

/// Makes a real DioException by asking a mock server for [status].
Future<DioException> fail(
  int status, {
  Object? body,
  Map<String, List<String>>? headers,
}) async {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'http://localhost:5080',
      validateStatus: (s) => s != null && s >= 200 && s < 300,
    ),
  );
  final adapter = DioAdapter(dio: dio);
  adapter.onGet('/api/x', (server) {
    server.reply(
      status,
      body ?? '',
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        ...?headers,
      },
    );
  });
  try {
    await dio.get<Object?>('/api/x');
  } on DioException catch (e) {
    return e;
  }
  throw StateError('expected a failure');
}

void main() {
  group('mapDioException', () {
    test('400 with field errors and code', () async {
      final e = await fail(
        400,
        body: {
          'status': 400,
          'title': 'x',
          'code': 'upload.empty',
          'errors': {
            'NewPassword': ['Too short'],
            'file': ['Empty'],
          },
        },
      );
      expect(
        mapDioException(e),
        const ValidationFailure({
          'newPassword': ['Too short'],
          'file': ['Empty'],
        }, code: 'upload.empty'),
      );
    });

    test('400 with a body but no errors is a validation failure', () async {
      final e = await fail(400, body: {'status': 400, 'title': 'Bad'});
      expect(mapDioException(e), const ValidationFailure({}));
    });

    test(
      '422 with a rule code is a validation failure with that code',
      () async {
        final e = await fail(
          422,
          body: {
            'status': 422,
            'title': 'Rule',
            'code': 'assignment.weight_exceeds_total',
          },
        );
        expect(
          mapDioException(e),
          const ValidationFailure({}, code: 'assignment.weight_exceeds_total'),
        );
      },
    );

    test('422 with no ProblemDetails body is a server failure', () async {
      final e = await fail(422);
      expect(mapDioException(e), const ServerFailure(null));
    });

    test('400 with no body is not a validation answer', () async {
      final e = await fail(400);
      expect(mapDioException(e), const ServerFailure(null));
    });

    test('401', () async {
      expect(
        mapDioException(await fail(401, body: {'status': 401})),
        const UnauthenticatedFailure(),
      );
      expect(mapDioException(await fail(401)), const UnauthenticatedFailure());
    });

    test('403 with code', () async {
      final e = await fail(
        403,
        body: {'status': 403, 'code': 'password.change_required'},
      );
      expect(
        mapDioException(e),
        const ForbiddenFailure(code: 'password.change_required'),
      );
      expect(mapDioException(await fail(403)), const ForbiddenFailure());
    });

    test('404 with and without code', () async {
      expect(
        mapDioException(
          await fail(404, body: {'code': 'student.target_not_found'}),
        ),
        const NotFoundFailure(code: 'student.target_not_found'),
      );
      expect(
        mapDioException(await fail(404, body: {'status': 404})),
        const NotFoundFailure(),
      );
    });

    test('409 with code', () async {
      expect(
        mapDioException(
          await fail(409, body: {'code': 'grade.version_conflict'}),
        ),
        const ConflictFailure(code: 'grade.version_conflict'),
      );
    });

    test('413 is a file-too-large field error', () async {
      expect(
        mapDioException(await fail(413, body: {'status': 413})),
        const ValidationFailure({
          'file': ['File is too large (max 25 MB).'],
        }, code: 'upload.too_large'),
      );
      expect(
        mapDioException(await fail(413)),
        const ValidationFailure({
          'file': ['File is too large (max 25 MB).'],
        }, code: 'upload.too_large'),
      );
    });

    test('428 with code', () async {
      expect(
        mapDioException(
          await fail(428, body: {'code': 'grade.if_match_required'}),
        ),
        const PreconditionRequiredFailure(code: 'grade.if_match_required'),
      );
    });

    test('429 with Retry-After seconds', () async {
      final e = await fail(
        429,
        body: {'status': 429},
        headers: {
          'retry-after': ['42'],
        },
      );
      expect(
        mapDioException(e),
        const RateLimitedFailure(retryAfter: Duration(seconds: 42)),
      );
    });

    test('429 without a readable Retry-After', () async {
      expect(
        mapDioException(await fail(429, body: {'status': 429})),
        const RateLimitedFailure(),
      );
      final date = await fail(
        429,
        headers: {
          'retry-after': ['Wed, 21 Oct 2026 07:28:00 GMT'],
        },
      );
      expect(mapDioException(date), const RateLimitedFailure());
      final negative = await fail(
        429,
        headers: {
          'retry-after': ['-5'],
        },
      );
      expect(mapDioException(negative), const RateLimitedFailure());
    });

    test('500 with a correlation id in the body', () async {
      final e = await fail(
        500,
        body: {'status': 500, 'title': 'boom', 'correlationId': 'abc-123'},
      );
      expect(mapDioException(e), const ServerFailure('abc-123'));
    });

    test('500 takes the correlation id from the header', () async {
      final e = await fail(
        500,
        headers: {
          'x-correlation-id': ['hdr-9'],
        },
      );
      expect(mapDioException(e), const ServerFailure('hdr-9'));
    });

    test('502 without a body', () async {
      expect(mapDioException(await fail(502)), const ServerFailure(null));
    });

    test('a body that is not JSON still maps by status', () async {
      final e = await fail(500, body: '<html>nginx</html>');
      expect(mapDioException(e), const ServerFailure(null));
    });

    test('no response is a network failure', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.connectionError,
        DioExceptionType.cancel,
        DioExceptionType.badCertificate,
      ]) {
        expect(
          mapDioException(
            DioException(
              requestOptions: RequestOptions(path: '/x'),
              type: type,
            ),
          ),
          const NetworkFailure(),
          reason: '$type',
        );
      }
    });

    test('an unreadable response is a server failure', () {
      final e = DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.unknown,
        error: const FormatException('bad'),
      );
      expect(mapDioException(e), const ServerFailure(null));
    });

    test('the sessionChanged marker gives Unauthenticated', () async {
      final e = await fail(400);
      e.requestOptions.extra[sessionChangedExtra] = true;
      expect(mapDioException(e), const UnauthenticatedFailure());
      final noResponse = DioException(
        requestOptions: RequestOptions(
          path: '/x',
          extra: {sessionChangedExtra: true},
        ),
        type: DioExceptionType.connectionError,
      );
      expect(mapDioException(noResponse), const UnauthenticatedFailure());
    });
  });

  group('guard', () {
    test('wraps a value', () async {
      expect(await guard(() async => 7), const Ok<int>(7));
    });

    test('maps a DioException', () async {
      final e = await fail(404);
      final result = await guard<int>(() async => throw e);
      expect(result, const Err<int>(NotFoundFailure()));
    });

    test('maps FormatException and TypeError to ServerFailure', () async {
      expect(
        await guard<int>(() async => throw const FormatException('x')),
        const Err<int>(ServerFailure(null)),
      );
      expect(
        await guard<int>(() async {
          final Object o = 'text';
          return o as int;
        }),
        const Err<int>(ServerFailure(null)),
      );
    });

    test('does not hide other errors', () async {
      await expectLater(
        guard<int>(() async => throw StateError('bug')),
        throwsStateError,
      );
    });
  });
}
