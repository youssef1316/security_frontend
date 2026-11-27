import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/network/api_paths.dart';
import 'package:frontend/features/courses/data/datasources/course_remote_data_source.dart';
import 'package:frontend/features/courses/data/models/material_dto.dart';
import 'package:frontend/features/courses/data/models/offering_dtos.dart';
import 'package:frontend/features/courses/data/repositories/material_repository_impl.dart';
import 'package:frontend/features/courses/data/repositories/offering_repository_impl.dart';
import 'package:frontend/features/courses/domain/bounded_paging.dart';
import 'package:frontend/features/courses/domain/usecases/find_offering_summary.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../../core/network/support.dart';
import '../student_support.dart';

const _studentOffering = {
  'offeringId': 'o1',
  'courseId': 'c1',
  'courseCode': 'CS101',
  'courseTitle': 'Intro to Security',
  'academicYear': '2026/27',
  'term': 'Autumn',
  'startDate': '2026-09-01',
  'endDate': '2027-01-15',
  'enrolmentStatus': 'Completed',
  'readOnly': true,
};

String _page(List<Object> items, {int page = 1, int totalPages = 1}) =>
    jsonEncode({
      'items': items,
      'page': page,
      'pageSize': 20,
      'totalCount': items.length,
      'totalPages': totalPages,
    });

Dio _dio() => Dio(
  BaseOptions(
    baseUrl: 'http://localhost:5080',
    validateStatus: (s) => s != null && s >= 200 && s < 300,
  ),
);

void main() {
  group('DTOs', () {
    test('StudentOfferingDto reads the exact backend fields', () {
      final dto = StudentOfferingDto.fromJson(_studentOffering);
      final entity = dto.toEntity();
      expect(entity.offeringId, 'o1');
      expect(entity.courseId, 'c1');
      expect(entity.courseCode, 'CS101');
      expect(entity.courseTitle, 'Intro to Security');
      expect(entity.academicYear, '2026/27');
      expect(entity.term, 'Autumn');
      // DateOnly: yyyy-MM-dd, kept as a UTC midnight.
      expect(entity.startDate, DateTime.utc(2026, 9, 1));
      expect(entity.endDate, DateTime.utc(2027, 1, 15));
      expect(entity.enrolmentStatus, 'Completed');
      expect(entity.readOnly, isTrue);
      expect(entity.roles, isEmpty);
    });

    test('StudentOfferingDto refuses a bad DateOnly', () {
      final dto = StudentOfferingDto.fromJson({
        ..._studentOffering,
        'startDate': '2026-02-30',
      });
      expect(dto.toEntity, throwsFormatException);
    });

    test('StaffOfferingDto reads roles and is never read-only', () {
      final entity = StaffOfferingDto.fromJson({
        'offeringId': 'o2',
        'courseId': 'c2',
        'courseCode': 'CS202',
        'courseTitle': 'Networks',
        'academicYear': '2026/27',
        'term': 'Spring',
        'startDate': '2027-02-01',
        'endDate': '2027-06-01',
        'roles': ['TA', 'Lecturer'],
      }).toEntity();
      expect(entity.roles, ['TA', 'Lecturer']);
      expect(entity.readOnly, isFalse);
      expect(entity.enrolmentStatus, isNull);
    });

    test('MaterialDto reads the exact backend fields and ISO dates', () {
      final entity = MaterialDto.fromJson({
        'id': 'm1',
        'offeringId': 'o1',
        'title': 'Lecture 1',
        'contentType': 'application/pdf',
        'sizeBytes': 2048,
        'sha256': 'ab' * 32,
        'visibleFrom': '2026-10-01T08:00:00+00:00',
        'createdAt': '2026-10-02T09:00:00.123Z',
      }).toEntity();
      expect(entity.title, 'Lecture 1');
      expect(entity.contentType, 'application/pdf');
      expect(entity.sizeBytes, 2048);
      expect(entity.sha256, 'ab' * 32);
      expect(entity.visibleFrom, DateTime.utc(2026, 10, 1, 8));
      expect(entity.createdAt.isUtc, isTrue);
      expect(entity.createdAt.year, 2026);
    });

    test('MaterialDto accepts a null visibleFrom', () {
      final entity = MaterialDto.fromJson({
        'id': 'm1',
        'offeringId': 'o1',
        'title': 'T',
        'contentType': 'text/plain',
        'sizeBytes': 1,
        'sha256': 'x',
        'visibleFrom': null,
        'createdAt': '2026-10-02T09:00:00Z',
      }).toEntity();
      expect(entity.visibleFrom, isNull);
    });
  });

  group('repositories', () {
    late Dio dio;
    late DioAdapter adapter;
    late OfferingRepositoryImpl offerings;
    late MaterialRepositoryImpl materials;

    setUp(() {
      dio = _dio();
      adapter = DioAdapter(dio: dio);
      final remote = CourseRemoteDataSource(dio);
      offerings = OfferingRepositoryImpl(remote);
      materials = MaterialRepositoryImpl(remote);
    });

    test('student offerings: the path, paged parsing and entities', () async {
      adapter.onGet(
        ApiPaths.studentOfferings(page: 2, pageSize: 20),
        (server) => server.reply(
          200,
          jsonDecode(_page([_studentOffering], totalPages: 3)),
        ),
      );
      final result = await offerings.listStudentOfferings(
        page: 2,
        pageSize: 20,
      );
      final page = okValue(result);
      expect(page.totalPages, 3);
      expect(page.items.single.courseCode, 'CS101');
      expect(page.items.single.readOnly, isTrue);
    });

    test('staff offerings use the staff path', () async {
      adapter.onGet(
        '/api/staff/offerings',
        (server) => server.reply(200, jsonDecode(_page([]))),
      );
      expect(await offerings.listStaffOfferings() is Ok, isTrue);
    });

    test('materials: the path carries the encoded offering id', () async {
      final scripted = ScriptedAdapter((r) => Reply(200, _page([])));
      final other = Dio(
        BaseOptions(
          validateStatus: (s) => s != null && s >= 200 && s < 300,
          contentType: Headers.jsonContentType,
        ),
      )..httpClientAdapter = scripted;
      final repo = MaterialRepositoryImpl(CourseRemoteDataSource(other));
      await repo.list('o 1/../x', page: 1, pageSize: 20);
      final request = scripted.requests.single;
      expect(request.path, '/api/offerings/o%201%2F..%2Fx/materials');
      expect(request.path, ApiPaths.materials('o 1/../x').split('?').first);
    });

    test('a refused id never reaches the network', () {
      expect(() => materials.list('..'), throwsArgumentError);
    });

    test('materials: paged parsing', () async {
      adapter.onGet(
        ApiPaths.materials('o1', page: 1, pageSize: 20),
        (server) => server.reply(200, {
          'items': [
            {
              'id': 'm1',
              'offeringId': 'o1',
              'title': 'Lecture 1',
              'contentType': 'application/pdf',
              'sizeBytes': 10,
              'sha256': 'ab' * 32,
              'visibleFrom': null,
              'createdAt': '2026-10-02T09:00:00Z',
            },
          ],
          'page': 1,
          'pageSize': 20,
          'totalCount': 1,
          'totalPages': 1,
        }),
      );
      final page = okValue(await materials.list('o1', page: 1, pageSize: 20));
      expect(page.items.single.title, 'Lecture 1');
    });

    test('failures map to Failure values', () async {
      for (final (status, expected) in <(int, Failure)>[
        (403, const ForbiddenFailure()),
        (404, const NotFoundFailure()),
        (429, const RateLimitedFailure()),
      ]) {
        final d = _dio();
        DioAdapter(dio: d).onGet(
          '/api/offerings/o1/materials',
          (server) => server.reply(status, ''),
        );
        final repo = MaterialRepositoryImpl(CourseRemoteDataSource(d));
        final result = await repo.list('o1');
        expect(errFailure(result), expected, reason: '$status');
      }
    });

    test('an unreadable body is a ServerFailure, not a crash', () async {
      adapter.onGet(
        '/api/student/offerings',
        (server) => server.reply(200, {'items': 'nope'}),
      );
      final result = await offerings.listStudentOfferings();
      expect(errFailure(result), isA<ServerFailure>());
    });

    test('a network error is a NetworkFailure', () async {
      adapter.onGet(
        '/api/student/offerings',
        (server) => server.throws(
          500,
          DioException.connectionError(
            requestOptions: RequestOptions(),
            reason: 'down',
          ),
        ),
      );
      final result = await offerings.listStudentOfferings();
      expect(errFailure(result), isA<NetworkFailure>());
    });
  });

  group('scanPages and FindOfferingSummary', () {
    test('the search reads at most 10 pages of 100', () async {
      final repo = FakeOfferingRepository(
        student: [for (var i = 0; i < 1500; i++) offering('o$i')],
      );
      final result = await FindOfferingSummary(repo)('o1400', staff: false);
      expect(errFailure(result), const NotFoundFailure());
      expect(repo.calls, hasLength(boundedMaxPages));
      expect(repo.calls.first, 'student 1 100');
      expect(repo.calls.last, 'student 10 100');
    });

    test('it finds an item on a later page and stops there', () async {
      final repo = FakeOfferingRepository(
        student: [for (var i = 0; i < 250; i++) offering('o$i')],
      );
      final result = await FindOfferingSummary(repo)('o150', staff: false);
      expect(okValue(result).offeringId, 'o150');
      expect(repo.calls, ['student 1 100', 'student 2 100']);
    });

    test('students search the student list, staff the staff list', () async {
      final repo = FakeOfferingRepository(
        student: [offering('s1')],
        staff: [offering('t1')],
      );
      final find = FindOfferingSummary(repo);
      expect(await find('t1', staff: false) is Err, isTrue);
      expect(await find('t1', staff: true) is Ok, isTrue);
      expect(repo.calls, ['student 1 100', 'staff 1 100']);
    });

    test('a failure ends the search and is returned', () async {
      final repo = FakeOfferingRepository(failure: const ForbiddenFailure());
      final result = await FindOfferingSummary(repo)('o1', staff: false);
      expect(errFailure(result), const ForbiddenFailure());
      expect(repo.calls, hasLength(1));
    });
  });
}
