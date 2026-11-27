import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/network/api_paths.dart';
import 'package:frontend/features/assignments/assignments_strings.dart';
import 'package:frontend/features/assignments/data/datasources/assignment_remote_data_source.dart';
import 'package:frontend/features/assignments/data/models/assignment_dto.dart';
import 'package:frontend/features/assignments/data/repositories/assignment_repository_impl.dart';
import 'package:frontend/features/assignments/domain/usecases/find_assignment.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../student_support.dart';

Map<String, Object?> _json({Object? maxMark = 100, String? instructions}) => {
  'id': 'a1',
  'offeringId': 'o1',
  'title': 'Essay',
  'instructions': instructions,
  'dueAt': '2026-12-01T12:00:00+00:00',
  'maxMark': maxMark,
  'createdAt': '2026-10-01T08:00:00Z',
  'updatedAt': '2026-10-02T08:00:00Z',
};

void main() {
  group('AssignmentDto', () {
    test('reads the exact backend fields', () {
      final entity = AssignmentDto.fromJson(
        _json(instructions: 'Write.'),
      ).toEntity();
      expect(entity.id, 'a1');
      expect(entity.offeringId, 'o1');
      expect(entity.title, 'Essay');
      expect(entity.instructions, 'Write.');
      expect(entity.dueAt, DateTime.utc(2026, 12, 1, 12));
      expect(entity.maxMark, 100.0);
      expect(entity.createdAt, DateTime.utc(2026, 10, 1, 8));
      expect(entity.updatedAt, DateTime.utc(2026, 10, 2, 8));
    });

    test('a decimal maxMark arrives as a JSON number', () {
      expect(AssignmentDto.fromJson(_json(maxMark: 87.5)).maxMark, 87.5);
      expect(AssignmentDto.fromJson(_json(maxMark: 999.99)).maxMark, 999.99);
    });

    test('instructions may be null', () {
      expect(AssignmentDto.fromJson(_json()).toEntity().instructions, isNull);
    });
  });

  test('formatMark drops needless zeros', () {
    expect(formatMark(100), '100');
    expect(formatMark(87.5), '87.5');
    expect(formatMark(0.25), '0.25');
    expect(formatMark(0), '0');
    expect(formatMark(999.99), '999.99');
    expect(formatMark(10.0), '10');
  });

  test('isOverdueAt is strict', () {
    final a = assignment('a1', dueAt: DateTime.utc(2026, 12, 1));
    expect(a.isOverdueAt(DateTime.utc(2026, 12, 1)), isFalse);
    expect(a.isOverdueAt(DateTime.utc(2026, 12, 1, 0, 0, 1)), isTrue);
  });

  group('repository', () {
    late Dio dio;
    late DioAdapter adapter;
    late AssignmentRepositoryImpl repo;

    setUp(() {
      dio = Dio(
        BaseOptions(
          baseUrl: 'http://localhost:5080',
          validateStatus: (s) => s != null && s >= 200 && s < 300,
        ),
      );
      adapter = DioAdapter(dio: dio);
      repo = AssignmentRepositoryImpl(AssignmentRemoteDataSource(dio));
    });

    test('parses a page from the assignments path', () async {
      adapter.onGet(
        ApiPaths.assignments('o1', page: 1, pageSize: 20),
        (server) => server.reply(200, {
          'items': [_json()],
          'page': 1,
          'pageSize': 20,
          'totalCount': 1,
          'totalPages': 1,
        }),
      );
      final page = okValue(await repo.list('o1', page: 1, pageSize: 20));
      expect(page.items.single.title, 'Essay');
      expect(page.totalCount, 1);
    });

    test('404 and 403 become failures', () async {
      adapter.onGet(
        ApiPaths.assignments('o1'),
        (server) => server.reply(404, ''),
      );
      adapter.onGet(
        ApiPaths.assignments('o2'),
        (server) => server.reply(403, jsonDecode('{"code":"x"}')),
      );
      expect(errFailure(await repo.list('o1')), const NotFoundFailure());
      expect(
        errFailure(await repo.list('o2')),
        const ForbiddenFailure(code: 'x'),
      );
    });
  });

  group('FindAssignment', () {
    test('finds an assignment on page 2 of the bounded search', () async {
      final repo = FakeAssignmentRepository([
        for (var i = 0; i < 150; i++) assignment('a$i'),
      ]);
      final result = await FindAssignment(repo)('o1', 'a120');
      expect(okValue(result).id, 'a120');
      expect(repo.pages, [1, 2]);
    });

    test('an unknown id is NotFound after the last page', () async {
      final repo = FakeAssignmentRepository([assignment('a1')]);
      final result = await FindAssignment(repo)('o1', 'zzz');
      expect(errFailure(result), const NotFoundFailure());
      expect(repo.pages, [1]);
    });
  });
}
