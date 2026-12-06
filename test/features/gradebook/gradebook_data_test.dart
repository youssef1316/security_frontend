import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/network/api_paths.dart';
import 'package:frontend/features/gradebook/data/datasources/gradebook_remote_data_source.dart';
import 'package:frontend/features/gradebook/data/models/gradebook_dto.dart';
import 'package:frontend/features/gradebook/data/repositories/gradebook_repository_impl.dart';
import 'package:frontend/features/gradebook/domain/entities/gradebook.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../student_support.dart';

/// The locked contract example, plus a student with nothing graded (nulls)
/// and one with a state and a result this app does not know.
Map<String, Object?> contractJson() => {
  'offeringId': 'o1',
  'passingGrade': 50.0,
  'assignments': [
    {
      'id': 'a1',
      'title': 'Essay',
      'maxMark': 100.0,
      'isGraded': true,
      'weightPercent': 30.0,
      'dueAt': '2026-11-01T23:59:00+00:00',
    },
    {
      'id': 'a2',
      'title': 'Quiz',
      'maxMark': 20,
      'isGraded': false,
      'weightPercent': null,
      'dueAt': '2026-11-15T12:00:00+00:00',
    },
  ],
  'students': {
    'items': [
      {
        'studentId': 's1',
        'displayName': 'Alice Student',
        'cells': [
          {'assignmentId': 'a1', 'state': 'Published', 'mark': 72.5},
          {'assignmentId': 'a2', 'state': 'Draft', 'mark': 15},
        ],
        'overallPercent': 68.4,
        'isProvisional': true,
        'result': 'Pass',
      },
      {
        'studentId': 's2',
        'displayName': 'Bob Student',
        'cells': [
          {'assignmentId': 'a1', 'state': 'NotDue', 'mark': null},
          {'assignmentId': 'a2', 'state': 'AwaitingGrade', 'mark': null},
        ],
        'overallPercent': null,
        'isProvisional': false,
        'result': null,
      },
      {
        'studentId': 's3',
        'displayName': 'Cy Student',
        'cells': [
          {'assignmentId': 'a1', 'state': 'Missing', 'mark': null},
          {'assignmentId': 'a2', 'state': 'SomethingNew', 'mark': null},
        ],
        'overallPercent': 0.0,
        'isProvisional': false,
        'result': 'Maybe',
      },
    ],
    'page': 1,
    'pageSize': 25,
    'totalCount': 3,
    'totalPages': 1,
  },
};

void main() {
  group('GradebookDto', () {
    test('reads the exact contract fields', () {
      final g = GradebookDto.fromJson(contractJson()).toEntity();
      expect(g.offeringId, 'o1');
      expect(g.passingGrade, 50.0);
      expect(g.assignments, hasLength(2));
      final a1 = g.assignments[0];
      expect(a1.id, 'a1');
      expect(a1.title, 'Essay');
      expect(a1.maxMark, 100.0);
      expect(a1.isGraded, isTrue);
      expect(a1.weightPercent, 30.0);
      expect(a1.dueAt, DateTime.utc(2026, 11, 1, 23, 59));
      // Ungraded: the weight is null.
      expect(g.assignments[1].isGraded, isFalse);
      expect(g.assignments[1].weightPercent, isNull);
      expect(g.assignments[1].maxMark, 20.0);

      expect(g.students.page, 1);
      expect(g.students.pageSize, 25);
      expect(g.students.totalCount, 3);
      expect(g.students.totalPages, 1);
      final alice = g.students.items.first;
      expect(alice.studentId, 's1');
      expect(alice.displayName, 'Alice Student');
      expect(alice.overallPercent, 68.4);
      expect(alice.isProvisional, isTrue);
      expect(alice.result, GradebookResult.pass);
      expect(alice.cells.map((c) => c.assignmentId), ['a1', 'a2']);
      expect(alice.cellFor('a1')!.state, GradebookCellState.published);
      expect(alice.cellFor('a1')!.mark, 72.5);
      expect(alice.cellFor('a2')!.state, GradebookCellState.draft);
      expect(alice.cellFor('a2')!.mark, 15.0);
      expect(alice.cellFor('zzz'), isNull);
    });

    test('nulls: no overall grade, no result, no mark', () {
      final bob = GradebookDto.fromJson(
        contractJson(),
      ).toEntity().students.items[1];
      expect(bob.overallPercent, isNull);
      expect(bob.result, isNull);
      expect(bob.cellFor('a1')!.state, GradebookCellState.notDue);
      expect(bob.cellFor('a1')!.mark, isNull);
      expect(bob.cellFor('a2')!.state, GradebookCellState.awaitingGrade);
    });

    test('an unknown state or result does not crash', () {
      final cy = GradebookDto.fromJson(
        contractJson(),
      ).toEntity().students.items[2];
      expect(cy.cellFor('a1')!.state, GradebookCellState.missing);
      expect(cy.cellFor('a2')!.state, GradebookCellState.unknown);
      expect(cy.result, isNull);
      expect(cy.overallPercent, 0.0);
    });

    test('an empty gradebook parses', () {
      final json = contractJson()
        ..['assignments'] = <Object?>[]
        ..['students'] = {
          'items': <Object?>[],
          'page': 1,
          'pageSize': 25,
          'totalCount': 0,
          'totalPages': 0,
        };
      final g = GradebookDto.fromJson(json).toEntity();
      expect(g.assignments, isEmpty);
      expect(g.students.items, isEmpty);
      expect(g.students.totalCount, 0);
    });
  });

  group('GradebookRepositoryImpl', () {
    late DioAdapter adapter;
    late GradebookRepositoryImpl repo;

    setUp(() {
      final dio = Dio(
        BaseOptions(
          baseUrl: 'http://localhost:5080',
          validateStatus: (s) => s != null && s >= 200 && s < 300,
        ),
      );
      adapter = DioAdapter(dio: dio);
      repo = GradebookRepositoryImpl(GradebookRemoteDataSource(dio));
    });

    test('reads the gradebook path and maps the body', () async {
      adapter.onGet(
        ApiPaths.gradebook('o1', page: 1, pageSize: 25),
        (server) => server.reply(200, contractJson()),
      );
      final g = okValue(await repo.get('o1', page: 1, pageSize: 25));
      expect(g.assignments.map((a) => a.title), ['Essay', 'Quiz']);
      expect(g.students.items, hasLength(3));
    });

    test('maps 401, 403, 404, a bad body and no network', () async {
      final path = ApiPaths.gradebook('o1');
      adapter.onGet(path, (server) => server.reply(401, ''));
      expect(errFailure(await repo.get('o1')), const UnauthenticatedFailure());
      adapter.onGet(path, (server) => server.reply(403, ''));
      expect(errFailure(await repo.get('o1')), const ForbiddenFailure());
      adapter.onGet(path, (server) => server.reply(404, ''));
      expect(errFailure(await repo.get('o1')), const NotFoundFailure());
      adapter.onGet(path, (server) => server.reply(200, {'oops': 1}));
      expect(errFailure(await repo.get('o1')), isA<ServerFailure>());
      adapter.onGet(path, (server) => server.reply(200, 'text'));
      expect(errFailure(await repo.get('o1')), isA<ServerFailure>());
    });
  });
}
