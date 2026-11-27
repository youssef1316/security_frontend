import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/network/api_paths.dart';
import 'package:frontend/features/submissions/data/datasources/submission_remote_data_source.dart';
import 'package:frontend/features/submissions/data/models/submission_dto.dart';
import 'package:frontend/features/submissions/data/repositories/submission_repository_impl.dart';
import 'package:frontend/features/submissions/domain/usecases/list_assignment_attempts.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../../core/network/support.dart';
import '../student_support.dart';

Map<String, Object?> _json({int attempt = 1, bool late = false}) => {
  'id': 's1',
  'offeringId': 'o1',
  'assignmentId': 'a1',
  'assignmentTitle': 'Essay',
  'attemptNo': attempt,
  'originalFilename': 'essay.pdf',
  'contentType': 'application/pdf',
  'sizeBytes': 4096,
  'sha256': 'ab' * 32,
  'submittedAt': '2026-11-20T08:30:00.5+00:00',
  'isLate': late,
};

String _jsonString(Map<String, Object?> m) => [
  '{',
  [for (final e in m.entries) '"${e.key}":${_encode(e.value)}'].join(','),
  '}',
].join();

String _encode(Object? v) => v is String ? '"$v"' : '$v';

Uint8List bytesOf(String text) => Uint8List.fromList(text.codeUnits);

void main() {
  group('SubmissionDto', () {
    test('reads the exact backend fields', () {
      final entity = SubmissionDto.fromJson(
        _json(attempt: 3, late: true),
      ).toEntity();
      expect(entity.id, 's1');
      expect(entity.offeringId, 'o1');
      expect(entity.assignmentId, 'a1');
      expect(entity.assignmentTitle, 'Essay');
      expect(entity.attemptNo, 3);
      expect(entity.originalFilename, 'essay.pdf');
      expect(entity.contentType, 'application/pdf');
      expect(entity.sizeBytes, 4096);
      expect(entity.sha256, 'ab' * 32);
      expect(entity.submittedAt.year, 2026);
      expect(entity.submittedAt.isUtc, isTrue);
      expect(entity.isLate, isTrue);
    });

    test('has no grade, mark or status field', () {
      // The DTO ignores such keys even if a server added them.
      final entity = SubmissionDto.fromJson({
        ..._json(),
        'grade': {'mark': 90},
        'mark': 90,
        'status': 'Published',
      }).toEntity();
      expect(entity.assignmentTitle, 'Essay');
    });
  });

  group('SubmissionRepositoryImpl', () {
    test('lists the student submissions from the right path', () async {
      final dio = Dio(
        BaseOptions(
          baseUrl: 'http://localhost:5080',
          validateStatus: (s) => s != null && s >= 200 && s < 300,
        ),
      );
      final adapter = DioAdapter(dio: dio);
      final repo = SubmissionRepositoryImpl(SubmissionRemoteDataSource(dio));
      adapter.onGet(
        ApiPaths.studentSubmissions(page: 1, pageSize: 20),
        (server) => server.reply(200, {
          'items': [_json()],
          'page': 1,
          'pageSize': 20,
          'totalCount': 1,
          'totalPages': 1,
        }),
      );
      final page = okValue(await repo.listMine(page: 1, pageSize: 20));
      expect(page.items.single.originalFilename, 'essay.pdf');

      adapter.onGet(
        ApiPaths.studentSubmissions(),
        (server) => server.reply(403, ''),
      );
      expect(errFailure(await repo.listMine()), const ForbiddenFailure());
    });

    group('submit', () {
      late ScriptedAdapter adapter;
      late SubmissionRepositoryImpl repo;

      setUp(() {
        adapter = ScriptedAdapter((r) => Reply(201, _jsonString(_json())));
        final dio = Dio(
          BaseOptions(
            validateStatus: (s) => s != null && s >= 200 && s < 300,
            contentType: Headers.jsonContentType,
          ),
        )..httpClientAdapter = adapter;
        repo = SubmissionRepositoryImpl(SubmissionRemoteDataSource(dio));
      });

      test('posts one multipart file part and nothing else', () async {
        final progress = <int>[];
        final result = await repo.submit(
          offeringId: 'o 1',
          assignmentId: 'a1',
          filename: 'essay.pdf',
          bytes: bytesOf('%PDF-1.4 hello'),
          onProgress: (sent, total) => progress.add(sent),
        );
        expect(okValue(result).attemptNo, 1);
        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/api/offerings/o%201/assignments/a1/submissions');
        expect(
          request.header('content-type'),
          startsWith('multipart/form-data; boundary='),
        );
        // Exactly one part, named "file", with the file name.
        expect(
          RegExp(
            'content-disposition',
            caseSensitive: false,
          ).allMatches(request.body),
          hasLength(1),
        );
        expect(request.body, contains('name="file"; filename="essay.pdf"'));
        expect(request.body, contains('%PDF-1.4 hello'));
        expect(progress, isNotEmpty);
      });

      test('errors map to failures (400 code, 413, 429, 403, 404)', () async {
        Future<Failure> failWith(Reply reply) async {
          final a = ScriptedAdapter((_) => reply);
          final dio = Dio(
            BaseOptions(
              validateStatus: (s) => s != null && s >= 200 && s < 300,
            ),
          )..httpClientAdapter = a;
          final r = SubmissionRepositoryImpl(SubmissionRemoteDataSource(dio));
          final result = await r.submit(
            offeringId: 'o1',
            assignmentId: 'a1',
            filename: 'a.pdf',
            bytes: bytesOf('x'),
          );
          return errFailure(result);
        }

        expect(
          await failWith(
            const Reply(
              400,
              '{"status":400,"code":"upload.empty","errors":{"file":["e"]}}',
            ),
          ),
          const ValidationFailure({
            'file': ['e'],
          }, code: 'upload.empty'),
        );
        expect(
          await failWith(const Reply(413)),
          const ValidationFailure({
            'file': ['File is too large (max 25 MB).'],
          }, code: 'upload.too_large'),
        );
        expect(await failWith(const Reply(429)), isA<RateLimitedFailure>());
        expect(await failWith(const Reply(403)), const ForbiddenFailure());
        expect(await failWith(const Reply(404)), const NotFoundFailure());
      });
    });
  });

  group('ListAssignmentAttempts', () {
    test('filters by assignment and puts the newest attempt first', () async {
      final repo = FakeSubmissionRepository([
        submission('s1', assignmentId: 'a1', attempt: 1),
        submission('s2', assignmentId: 'a2', attempt: 1),
        submission('s3', assignmentId: 'a1', attempt: 2),
      ]);
      final result = await ListAssignmentAttempts(repo)('a1');
      final attempts = okValue(result);
      expect(attempts.map((s) => s.id), ['s3', 's1']);
    });

    test('reads more than one page', () async {
      final repo = FakeSubmissionRepository([
        for (var i = 0; i < 230; i++)
          submission(
            's$i',
            assignmentId: i.isEven ? 'a1' : 'a2',
            attempt: i + 1,
          ),
      ]);
      final result = await ListAssignmentAttempts(repo)('a1');
      expect(okValue(result), hasLength(115));
    });
  });
}
