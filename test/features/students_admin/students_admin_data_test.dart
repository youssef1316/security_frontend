import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/features/students_admin/data/datasources/students_admin_remote_data_source.dart';
import 'package:frontend/features/students_admin/data/models/students_admin_dtos.dart';
import 'package:frontend/features/students_admin/data/models/students_admin_request_dtos.dart';
import 'package:frontend/features/students_admin/data/repositories/students_admin_repository_impl.dart';
import 'package:frontend/features/students_admin/domain/entities/enrolment_status.dart';
import 'package:frontend/features/students_admin/domain/students_admin_rules.dart';
import 'package:frontend/features/students_admin/domain/usecases/find_admin_offering.dart';

import '../student_support.dart' show errFailure, okValue;
import 'students_admin_support.dart';

/// A request with its full URI (the query string included).
class _Sent {
  _Sent(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final String body;
}

/// Records every request and answers from [answer].
class _Adapter implements HttpClientAdapter {
  _Adapter(this.answer);

  final (int, String) Function(_Sent sent) answer;
  final List<_Sent> sent = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final chunks = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        chunks.addAll(chunk);
      }
    }
    final s = _Sent(options.method, options.uri, utf8.decode(chunks));
    sent.add(s);
    final (status, body) = answer(s);
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        if (body.isNotEmpty)
          Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Adapter adapter) => Dio(
  BaseOptions(
    validateStatus: (s) => s != null && s >= 200 && s < 300,
    contentType: Headers.jsonContentType,
  ),
)..httpClientAdapter = adapter;

Map<String, Object?> _page(
  List<Object?> items, {
  int page = 1,
  int totalPages = 1,
}) => {
  'items': items,
  'page': page,
  'pageSize': 20,
  'totalCount': items.length,
  'totalPages': totalPages,
};

Map<String, Object?> _enrolmentJson(String id, {String status = 'active'}) => {
  'id': id,
  'offeringId': 'o1',
  'studentId': 'st-$id',
  'fullName': 'Alice <b>x</b>',
  'universityId': 'U1',
  'status': status,
  'enrolledAt': '2026-09-03T10:30:00+00:00',
};

void main() {
  group('request bodies carry only client-settable fields', () {
    test('the enrol body is exactly {studentId}', () {
      final json = const EnrolStudentRequestDto(studentId: 's1').toJson();
      expect(json, {'studentId': 's1'});
      for (final key in ['offeringId', 'enrolledBy', 'status', 'id']) {
        expect(json.containsKey(key), isFalse);
      }
    });

    test('the status body is exactly {status} with the API spellings', () {
      for (final (status, text) in [
        (EnrolmentStatus.active, 'active'),
        (EnrolmentStatus.withdrawn, 'withdrawn'),
        (EnrolmentStatus.completed, 'completed'),
      ]) {
        final json = ChangeEnrolmentStatusRequestDto.fromStatus(
          status,
        ).toJson();
        expect(json, {'status': text});
        expect(json.keys, ['status']);
      }
    });
  });

  group('response DTOs', () {
    test('the offering has only code, title, year and term', () {
      final o = AdminOfferingDto.fromJson({
        'id': 'o1',
        'courseCode': 'CS101',
        'courseTitle': 'Intro <i>1</i>',
        'academicYear': '2026/27',
        'term': 'Term 1',
        'startDate': '2026-09-01',
        'courseDirector': 'Someone',
      }).toEntity();
      expect(o.id, 'o1');
      expect(o.courseCode, 'CS101');
      expect(o.courseTitle, 'Intro <i>1</i>');
      expect(o.academicYear, '2026/27');
      expect(o.term, 'Term 1');
    });

    test('the enrolment reads name, university id, status and a UTC date', () {
      final e = EnrolmentDto.fromJson(_enrolmentJson('e1')).toEntity();
      expect(e.id, 'e1');
      expect(e.offeringId, 'o1');
      expect(e.studentId, 'st-e1');
      expect(e.fullName, 'Alice <b>x</b>');
      expect(e.universityId, 'U1');
      expect(e.status, EnrolmentStatus.active);
      expect(e.enrolledAt, DateTime.utc(2026, 9, 3, 10, 30));
      expect(e.enrolledAt.isUtc, isTrue);
    });

    test('an unknown status is an error, never a guess', () {
      expect(
        () => EnrolmentDto.fromJson(
          _enrolmentJson('e1', status: 'Active'),
        ).toEntity(),
        throwsFormatException,
      );
    });

    test('the lookup entry has id, name and university id', () {
      final s = StudentLookupEntryDto.fromJson({
        'id': 's1',
        'fullName': 'Pat',
        'universityId': null,
      }).toEntity();
      expect(s.id, 's1');
      expect(s.universityId, isNull);
    });
  });

  group('the D11 moves', () {
    test('active goes to withdrawn or completed, withdrawn to active, '
        'completed nowhere', () {
      expect(EnrolmentStatus.active.allowedTargets, [
        EnrolmentStatus.withdrawn,
        EnrolmentStatus.completed,
      ]);
      expect(EnrolmentStatus.withdrawn.allowedTargets, [
        EnrolmentStatus.active,
      ]);
      expect(EnrolmentStatus.completed.allowedTargets, isEmpty);
    });

    test('fromApi knows only the three spellings', () {
      expect(EnrolmentStatus.fromApi('withdrawn'), EnrolmentStatus.withdrawn);
      expect(EnrolmentStatus.fromApi('Withdrawn'), isNull);
      expect(EnrolmentStatus.fromApi(''), isNull);
    });
  });

  group('student query rules', () {
    test('100 characters are fine, 101 are too long', () {
      expect(checkStudentQuery('a' * 100), isNull);
      expect(checkStudentQuery('a' * 101), StudentQueryProblem.tooLong);
    });

    test('control characters are refused, other text is fine', () {
      for (final bad in [
        'a\u0000b',
        'a\u0007',
        'a\nb',
        'a\tb',
        '\u007f',
        '\u0085',
      ]) {
        expect(
          checkStudentQuery(bad),
          StudentQueryProblem.controlCharacter,
          reason: bad.codeUnits.toString(),
        );
      }
      for (final ok in ['', 'Al Ice', "O'Brien", 'Zoë', '12345', '<b>']) {
        expect(checkStudentQuery(ok), isNull, reason: ok);
      }
    });
  });

  group('students admin repository', () {
    late _Adapter adapter;
    late StudentsAdminRepositoryImpl repo;

    setUp(() {
      adapter = _Adapter((s) {
        final path = s.uri.path;
        if (s.method == 'GET' && path == '/api/students-admin/offerings') {
          return (
            200,
            jsonEncode(
              _page([
                {
                  'id': 'o/1',
                  'courseCode': 'CS101',
                  'courseTitle': 'Intro',
                  'academicYear': '2026/27',
                  'term': 'Term 1',
                },
              ]),
            ),
          );
        }
        if (s.method == 'GET' && path == '/api/students-admin/students') {
          return (
            200,
            jsonEncode(
              _page([
                {'id': 's1', 'fullName': 'Pat', 'universityId': 'P1'},
              ]),
            ),
          );
        }
        if (s.method == 'GET' && path.endsWith('/enrolments')) {
          return (200, jsonEncode(_page([_enrolmentJson('e1')])));
        }
        if (s.method == 'POST') return (201, jsonEncode(_enrolmentJson('e9')));
        if (s.method == 'PATCH') {
          return (200, jsonEncode(_enrolmentJson('e1', status: 'withdrawn')));
        }
        return (404, '');
      });
      repo = StudentsAdminRepositoryImpl(
        StudentsAdminRemoteDataSource(_dio(adapter)),
      );
    });

    test('offerings is a GET with paging', () async {
      final result = await repo.listOfferings(page: 2, pageSize: 20);
      expect(okValue(result).items.single.courseCode, 'CS101');
      final s = adapter.sent.single;
      expect(s.method, 'GET');
      expect(s.uri.path, '/api/students-admin/offerings');
      expect(s.uri.queryParameters, {'page': '2', 'pageSize': '20'});
    });

    test('enrolments: encoded offering id, status filter, paging', () async {
      final result = await repo.listEnrolments(
        'o 1/../x',
        status: EnrolmentStatus.withdrawn,
        page: 3,
        pageSize: 20,
      );
      expect(okValue(result).items.single.id, 'e1');
      final s = adapter.sent.single;
      expect(s.method, 'GET');
      expect(
        s.uri.toString().split('?').first,
        '/api/students-admin/offerings/o%201%2F..%2Fx/enrolments',
      );
      expect(s.uri.queryParameters, {
        'status': 'withdrawn',
        'page': '3',
        'pageSize': '20',
      });
    });

    test('enrolments without a filter sends no status', () async {
      await repo.listEnrolments('o1');
      expect(
        adapter.sent.single.uri.queryParameters.containsKey('status'),
        isFalse,
      );
      expect(adapter.sent.single.uri.query, isEmpty);
    });

    test('every status has its API spelling in the filter', () async {
      for (final status in EnrolmentStatus.values) {
        adapter.sent.clear();
        await repo.listEnrolments('o1', status: status);
        expect(
          adapter.sent.single.uri.queryParameters['status'],
          status.apiName,
        );
      }
    });

    test('students: q is sent encoded, with paging', () async {
      final result = await repo.searchStudents(
        query: 'a&b=c d',
        page: 2,
        pageSize: 10,
      );
      expect(okValue(result).items.single.id, 's1');
      final s = adapter.sent.single;
      expect(s.method, 'GET');
      expect(s.uri.path, '/api/students-admin/students');
      expect(s.uri.queryParameters, {
        'q': 'a&b=c d',
        'page': '2',
        'pageSize': '10',
      });
      expect(s.uri.hasFragment, isFalse);
    });

    test('students without a query sends no q', () async {
      await repo.searchStudents();
      expect(adapter.sent.single.uri.query, isEmpty);
    });

    test(
      'enrol is a POST of exactly {studentId} on the encoded path',
      () async {
        final result = await repo.enrol('o 1', 's/1');
        expect(result, isA<Ok<void>>());
        final s = adapter.sent.single;
        expect(s.method, 'POST');
        expect(s.uri.path, '/api/students-admin/offerings/o%201/enrolments');
        expect(jsonDecode(s.body), {'studentId': 's/1'});
      },
    );

    test('changeStatus is a PATCH of exactly {status}', () async {
      final result = await repo.changeStatus('e 1', EnrolmentStatus.completed);
      expect(result, isA<Ok<void>>());
      final s = adapter.sent.single;
      expect(s.method, 'PATCH');
      expect(s.uri.path, '/api/students-admin/enrolments/e%201');
      expect(jsonDecode(s.body), {'status': 'completed'});
    });

    test(
      'a created enrolment is a success even when the body is unreadable',
      () async {
        final odd = StudentsAdminRepositoryImpl(
          StudentsAdminRemoteDataSource(_dio(_Adapter((s) => (201, '[1,2]')))),
        );
        expect(await odd.enrol('o1', 's1'), isA<Ok<void>>());
      },
    );

    test('a list with the wrong shape is a ServerFailure', () async {
      final odd = StudentsAdminRepositoryImpl(
        StudentsAdminRemoteDataSource(_dio(_Adapter((s) => (200, '[]')))),
      );
      expect(errFailure(await odd.listOfferings()), const ServerFailure(null));
    });

    test('errors map to failures with their codes', () async {
      Future<Failure> fail(
        int status,
        String body, {
        bool patch = false,
      }) async {
        final r = StudentsAdminRepositoryImpl(
          StudentsAdminRemoteDataSource(_dio(_Adapter((s) => (status, body)))),
        );
        return errFailure(
          patch
              ? await r.changeStatus('e1', EnrolmentStatus.active)
              : await r.enrol('o1', 's1'),
        );
      }

      expect(
        await fail(404, '{"status":404,"code":"student.target_not_found"}'),
        const NotFoundFailure(code: 'student.target_not_found'),
      );
      expect(await fail(404, '{"status":404}'), const NotFoundFailure());
      expect(
        await fail(409, '{"status":409,"code":"enrolment.self_grading"}'),
        const ConflictFailure(code: 'enrolment.self_grading'),
      );
      expect(
        await fail(409, '{"status":409,"code":"enrolment.exists"}'),
        const ConflictFailure(code: 'enrolment.exists'),
      );
      expect(
        await fail(
          409,
          '{"status":409,"code":"enrolment.invalid_transition"}',
          patch: true,
        ),
        const ConflictFailure(code: 'enrolment.invalid_transition'),
      );
      expect(
        await fail(
          409,
          '{"status":409,"code":"enrolment.student_not_eligible"}',
          patch: true,
        ),
        const ConflictFailure(code: 'enrolment.student_not_eligible'),
      );
      expect(await fail(403, ''), const ForbiddenFailure());
    });
  });

  group('FindAdminOffering', () {
    test('finds an offering on a later page, case-insensitively', () async {
      final repo = FakeStudentsAdminRepository(
        offerings: [
          for (var i = 0; i < 150; i++) adminOffering('O$i', code: 'C$i'),
        ],
      );
      final found = await FindAdminOffering(repo)('o120');
      expect(okValue(found).courseCode, 'C120');
      // Two pages of 100 were read, no more.
      expect(repo.offeringCalls, ['1 100', '2 100']);
    });

    test('a missing offering is a NotFoundFailure', () async {
      final repo = FakeStudentsAdminRepository(
        offerings: [adminOffering('o1')],
      );
      expect(
        errFailure(await FindAdminOffering(repo)('zz')),
        const NotFoundFailure(),
      );
    });

    test('the search is bounded to 10 pages', () async {
      final repo = FakeStudentsAdminRepository(
        offerings: [for (var i = 0; i < 1200; i++) adminOffering('o$i')],
      );
      final result = await FindAdminOffering(repo)('o1150');
      expect(errFailure(result), const NotFoundFailure());
      expect(repo.offeringCalls, hasLength(10));
    });

    test('a failure ends the search', () async {
      final repo = FakeStudentsAdminRepository()
        ..offeringsFailure = const ForbiddenFailure();
      expect(
        errFailure(await FindAdminOffering(repo)('o1')),
        const ForbiddenFailure(),
      );
    });
  });
}
