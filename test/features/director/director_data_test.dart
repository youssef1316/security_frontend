import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/validation/validators.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/network/api_paths.dart';
import 'package:frontend/features/courses/data/datasources/course_remote_data_source.dart';
import 'package:frontend/features/courses/data/models/offering_dtos.dart';
import 'package:frontend/features/courses/data/repositories/offering_repository_impl.dart';
import 'package:frontend/features/director/data/datasources/director_remote_data_source.dart';
import 'package:frontend/features/director/data/models/director_dtos.dart';
import 'package:frontend/features/director/data/models/director_request_dtos.dart';
import 'package:frontend/features/director/data/repositories/director_repository_impl.dart';
import 'package:frontend/features/director/domain/director_rules.dart';
import 'package:frontend/features/director/domain/entities/course.dart';
import 'package:frontend/features/director/domain/entities/offering_input.dart';
import 'package:frontend/features/director/domain/entities/staff.dart';
import 'package:frontend/features/director/domain/semester.dart';
import 'package:frontend/features/director/domain/usecases/find_director_assignment.dart';
import 'package:frontend/features/grades/data/datasources/grade_remote_data_source.dart';
import 'package:frontend/features/grades/data/models/edit_grade_request_dto.dart';
import 'package:frontend/features/grades/data/repositories/grade_repository_impl.dart';
import 'package:frontend/features/grades/domain/entities/grade_edit.dart';
import 'package:frontend/features/grades/domain/entities/submission_grade.dart';

import '../../core/network/support.dart';
import '../student_support.dart';

Dio _dio(ScriptedAdapter adapter) => Dio(
  BaseOptions(
    validateStatus: (s) => s != null && s >= 200 && s < 300,
    contentType: Headers.jsonContentType,
  ),
)..httpClientAdapter = adapter;

Map<String, Object?> _page(List<Object?> items, {int totalPages = 1}) => {
  'items': items,
  'page': 1,
  'pageSize': 20,
  'totalCount': items.length,
  'totalPages': totalPages,
};

Map<String, Object?> _gradeJson({String etag = '"200"', double mark = 90}) => {
  'id': 'g1',
  'submissionId': 's1',
  'mark': mark,
  'feedback': 'Fine',
  'status': 'published',
  'gradedBy': 'u-grader',
  'updatedAt': '2026-11-21T09:00:00+00:00',
  'releasedAt': '2026-11-22T09:00:00+00:00',
  'etag': etag,
};

Map<String, Object?> _assignmentJson(String id) => {
  'id': id,
  'offeringId': 'o1',
  'title': 'Essay <i>1</i>',
  'dueAt': '2026-12-01T12:00:00+00:00',
  'maxMark': 99.5,
};

void main() {
  group('request bodies carry only client-settable fields', () {
    test('the course body is exactly {code, title, credits, description, '
        'programmeId} (no departmentId)', () {
      final json = CourseRequestDto.fromInput(
        const CourseInput(
          code: 'CS101',
          title: 'Intro',
          credits: 15,
          description: 'About it',
          programmeId: 'p1',
        ),
      ).toJson();
      expect(json, {
        'code': 'CS101',
        'title': 'Intro',
        'credits': 15,
        'description': 'About it',
        'programmeId': 'p1',
      });
      expect(json.containsKey('createdBy'), isFalse);
      expect(json.containsKey('departmentId'), isFalse);
      // Nulls stay in the body.
      final empty = CourseRequestDto.fromInput(
        const CourseInput(code: 'CS101', title: 'Intro', credits: 15),
      ).toJson();
      expect(empty.keys, hasLength(5));
      expect(empty['description'], isNull);
      expect(empty['programmeId'], isNull);
    });

    test('the offering body is {academicYear, term, passingGrade} with no '
        'dates', () {
      final json = OfferingRequestDto.fromInput(
        const OfferingInput(
          academicYear: '2026/27',
          semester: Semester.semester1,
          passingGrade: 55.5,
        ),
      ).toJson();
      expect(json, {
        'academicYear': '2026/27',
        'term': 'Semester 1',
        'passingGrade': 55.5,
      });
      expect(json.containsKey('startDate'), isFalse);
      expect(json.containsKey('endDate'), isFalse);
      // No passing grade: the key is left out (the server uses 50).
      final noGrade = OfferingRequestDto.fromInput(
        const OfferingInput(
          academicYear: '2026/27',
          semester: Semester.semester2,
        ),
      ).toJson();
      expect(noGrade, {'academicYear': '2026/27', 'term': 'Semester 2'});
    });

    test('the passing grade body is exactly {passingGrade}', () {
      expect(const PassingGradeRequestDto(60).toJson(), {'passingGrade': 60});
    });

    test('the staff body is exactly {userId, role, validUntil}', () {
      final json = StaffAssignmentRequestDto.fromInput(
        StaffAssignmentInput(
          userId: 'u1',
          role: StaffRole.lecturer,
          validUntil: DateTime(2027, 2, 1, 10),
        ),
      ).toJson();
      expect(json.keys, unorderedEquals(['userId', 'role', 'validUntil']));
      expect(json['role'], 'Lecturer');
      expect(
        json['validUntil'],
        DateTime(2027, 2, 1, 10).toUtc().toIso8601String(),
      );
      expect((json['validUntil']! as String).endsWith('Z'), isTrue);
      expect(json.containsKey('assignedBy'), isFalse);
      final open = StaffAssignmentRequestDto.fromInput(
        const StaffAssignmentInput(userId: 'u1', role: StaffRole.ta),
      ).toJson();
      expect(open, {'userId': 'u1', 'role': 'TA', 'validUntil': null});
    });

    test('the grade PATCH body has only the changed keys', () {
      Map<String, Object?> body(GradeEdit e) =>
          EditGradeRequestDto.fromEdit(e).toJson();
      expect(body(const GradeEdit(mark: 75.5)), {'mark': 75.5});
      expect(body(const GradeEdit(feedback: 'New')), {'feedback': 'New'});
      // An empty feedback clears it and is sent as "".
      expect(body(const GradeEdit(feedback: '')), {'feedback': ''});
      expect(body(const GradeEdit(mark: 1, feedback: 'x')), {
        'mark': 1.0,
        'feedback': 'x',
      });
      expect(const GradeEdit().isEmpty, isTrue);
      expect(const GradeEdit(feedback: '').isEmpty, isFalse);
      // The version is a header, never a body key.
      for (final key in ['etag', 'version', 'ifMatch', 'status']) {
        expect(
          body(const GradeEdit(mark: 1, feedback: 'x')).containsKey(key),
          isFalse,
        );
      }
    });
  });

  group('response DTOs', () {
    test('DirectorAssignmentDto reads the D98 fields', () {
      final a = DirectorAssignmentDto.fromJson(
        _assignmentJson('a1'),
      ).toEntity();
      expect(a.id, 'a1');
      expect(a.offeringId, 'o1');
      expect(a.title, 'Essay <i>1</i>');
      expect(a.dueAt, DateTime.utc(2026, 12, 1, 12));
      expect(a.maxMark, 99.5);
    });

    test('DepartmentDto reads the programmes', () {
      final d = DepartmentDto.fromJson({
        'id': 'd1',
        'code': 'CS',
        'name': 'Computer Science',
        'programmes': [
          {'id': 'p1', 'code': 'BSC', 'name': 'BSc'},
        ],
      }).toEntity();
      expect(d.programmes.single.id, 'p1');
      expect(
        DepartmentDto.fromJson({
          'id': 'd',
          'code': 'c',
          'name': 'n',
        }).toEntity().programmes,
        isEmpty,
      );
    });

    test('StaffMemberDto reads the role and an open end', () {
      final m = StaffMemberDto.fromJson({
        'userId': 'u1',
        'fullName': 'Tara',
        'universityId': null,
        'role': 'TA',
        'validFrom': '2026-09-01T08:00:00+00:00',
        'validUntil': null,
      }).toEntity();
      expect(m.role, StaffRole.ta);
      expect(m.universityId, isNull);
      expect(m.validUntil, isNull);
      expect(
        () => StaffMemberDto.fromJson({
          'userId': 'u1',
          'fullName': 'X',
          'role': 'CourseDirector',
          'validFrom': '2026-09-01T08:00:00+00:00',
        }).toEntity(),
        throwsFormatException,
      );
    });

    test('the offering list reads id as the offering id', () {
      final o = DirectedOfferingDto.fromJson(
        DirectedOfferingDtoForTest.json,
      ).toEntity();
      expect(o.offeringId, 'o1');
      expect(o.courseId, 'c1');
      expect(o.startDate, DateTime.utc(2026, 9, 15));
      expect(o.endDate, DateTime.utc(2026, 12, 15));
      // The new fields: passing grade, week count and the weeks.
      expect(o.passingGrade, 55);
      expect(o.weekCount, 12);
      expect(o.weeks.map((w) => w.number), [1, 2]);
      expect(o.weeks.first.startDate, DateTime.utc(2026, 9, 15));
      expect(o.weeks.first.endDate, DateTime.utc(2026, 9, 21));
    });

    test('an offering without the new fields falls back to the defaults', () {
      final o = DirectedOfferingDto.fromJson(
        {...DirectedOfferingDtoForTest.json}..removeWhere(
          (k, _) => {'passingGrade', 'weekCount', 'weeks'}.contains(k),
        ),
      ).toEntity();
      expect(o.passingGrade, 50);
      expect(o.weekCount, 12);
      expect(o.weeks, isEmpty);
    });
  });

  group('director repository', () {
    late ScriptedAdapter adapter;
    late DirectorRepositoryImpl repo;

    setUp(() {
      adapter = ScriptedAdapter((r) {
        switch ((r.method, r.path)) {
          case ('GET', '/api/departments'):
            return Reply(
              200,
              jsonEncode([
                {
                  'id': 'd1',
                  'code': 'CS',
                  'name': 'CS',
                  'programmes': <Object?>[],
                },
              ]),
            );
          case ('POST', '/api/courses'):
            return Reply(
              201,
              jsonEncode({
                'id': 'c9',
                'departmentId': 'd1',
                'programmeId': null,
                'code': 'CS101',
                'title': 'Intro',
                'credits': 15,
                'description': null,
              }),
            );
          case ('GET', '/api/offerings/o%201/staff'):
            return Reply(
              200,
              jsonEncode([
                {
                  'userId': 'u1',
                  'fullName': 'Tara',
                  'universityId': 'T1',
                  'role': 'TA',
                  'validFrom': '2026-09-01T08:00:00+00:00',
                  'validUntil': null,
                },
              ]),
            );
          case ('GET', '/api/staff-directory'):
            return Reply(
              200,
              jsonEncode(
                _page([
                  {'id': 'u2', 'fullName': 'Lena', 'universityId': null},
                ]),
              ),
            );
          case ('GET', '/api/director/offerings/o%201/assignments'):
            return Reply(200, jsonEncode(_page([_assignmentJson('a/1')])));
        }
        return r.method == 'GET' ? const Reply(404) : const Reply(201);
      });
      repo = DirectorRepositoryImpl(DirectorRemoteDataSource(_dio(adapter)));
    });

    test('departments is a GET of the unpaged list', () async {
      final result = await repo.listDepartments();
      expect(okValue(result).single.code, 'CS');
      expect(adapter.requests.single.path, '/api/departments');
    });

    test(
      'createCourse is a POST of the five fields (no department) and returns '
      'the id',
      () async {
        final result = await repo.createCourse(
          const CourseInput(code: 'CS101', title: 'Intro', credits: 15),
        );
        expect(okValue(result).id, 'c9');
        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/api/courses');
        expect(jsonDecode(request.body), {
          'code': 'CS101',
          'title': 'Intro',
          'credits': 15,
          'description': null,
          'programmeId': null,
        });
      },
    );

    test('createOffering is a POST on the encoded course path', () async {
      final result = await repo.createOffering(
        'c 1',
        const OfferingInput(
          academicYear: '2026/27',
          semester: Semester.semester2,
        ),
      );
      expect(result, isA<Ok<void>>());
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/courses/c%201/offerings');
      expect(jsonDecode(request.body), {
        'academicYear': '2026/27',
        'term': 'Semester 2',
      });
    });

    test('setPassingGrade is a PATCH on the encoded director path', () async {
      final result = await repo.setPassingGrade('o 1', 62.5);
      expect(result, isA<Ok<void>>());
      final request = adapter.requests.single;
      expect(request.method, 'PATCH');
      expect(request.path, '/api/director/offerings/o%201/passing-grade');
      expect(jsonDecode(request.body), {'passingGrade': 62.5});
    });

    test('the D98 list is a GET on the director assignments path', () async {
      final result = await repo.listAssignments('o 1', page: 2, pageSize: 100);
      expect(okValue(result).items.single.id, 'a/1');
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/api/director/offerings/o%201/assignments');
      expect(adapter.requests.single.path, isNot(contains('/api/offerings/')));
    });

    test(
      'staff is a GET, assign a POST, end a DELETE on encoded paths',
      () async {
        expect(okValue(await repo.listStaff('o 1')).single.fullName, 'Tara');
        await repo.assignStaff(
          'o 1',
          const StaffAssignmentInput(userId: 'u1', role: StaffRole.lecturer),
        );
        await repo.endStaffAssignment('o 1', 'u/1', StaffRole.lecturer);
        final posts = adapter.requests.where((r) => r.method == 'POST');
        expect(posts.single.path, '/api/offerings/o%201/staff');
        expect(jsonDecode(posts.single.body), {
          'userId': 'u1',
          'role': 'Lecturer',
          'validUntil': null,
        });
        final delete = adapter.requests.last;
        expect(delete.method, 'DELETE');
        expect(delete.path, '/api/offerings/o%201/staff/u%2F1/Lecturer');
        expect(delete.body, isEmpty);
      },
    );

    test('the staff directory is searched with role, q and paging', () async {
      final result = await repo.searchStaffDirectory(
        role: StaffRole.ta,
        query: 'le na',
        page: 2,
        pageSize: 10,
      );
      expect(okValue(result).items.single.id, 'u2');
      expect(adapter.requests.single.path, '/api/staff-directory');
      expect(
        ApiPaths.staffDirectory(role: 'TA', q: 'le na', page: 2, pageSize: 10),
        '/api/staff-directory?role=TA&q=le+na&page=2&pageSize=10',
      );
    });

    test('errors map to failures', () async {
      final failing = DirectorRepositoryImpl(
        DirectorRemoteDataSource(
          _dio(
            ScriptedAdapter((r) {
              if (r.path == '/api/courses') {
                return const Reply(
                  409,
                  '{"status":409,"code":"course.code_taken"}',
                );
              }
              if (r.method == 'POST') {
                return const Reply(
                  409,
                  '{"status":409,"code":"staff.self_grading"}',
                );
              }
              if (r.method == 'DELETE') return const Reply(404);
              return const Reply(403);
            }),
          ),
        ),
      );
      const course = CourseInput(code: 'CS101', title: 'Intro', credits: 15);
      expect(
        errFailure(await failing.createCourse(course)),
        const ConflictFailure(code: 'course.code_taken'),
      );
      expect(
        errFailure(
          await failing.assignStaff(
            'o1',
            const StaffAssignmentInput(userId: 'u', role: StaffRole.ta),
          ),
        ),
        const ConflictFailure(code: 'staff.self_grading'),
      );
      expect(
        errFailure(await failing.endStaffAssignment('o1', 'u', StaffRole.ta)),
        const NotFoundFailure(),
      );
      expect(
        errFailure(await failing.listDepartments()),
        const ForbiddenFailure(),
      );
    });
  });

  group('FindDirectorAssignment', () {
    test('finds by id (case blind) in the D98 list, else not found', () async {
      final adapter = ScriptedAdapter(
        (r) => Reply(
          200,
          jsonEncode(_page([_assignmentJson('A1'), _assignmentJson('a2')])),
        ),
      );
      final repo = DirectorRepositoryImpl(
        DirectorRemoteDataSource(_dio(adapter)),
      );
      final find = FindDirectorAssignment(repo);
      expect(okValue(await find('o1', 'a1')).id, 'A1');
      expect(errFailure(await find('o1', 'missing')), const NotFoundFailure());
      expect(
        adapter.requests.every(
          (r) => r.path == '/api/director/offerings/o1/assignments',
        ),
        isTrue,
      );
    });
  });

  group('directed offerings', () {
    test('GET /api/director/offerings maps id to offeringId', () async {
      final adapter = ScriptedAdapter(
        (r) => Reply(200, jsonEncode(_page([DirectedOfferingDtoForTest.json]))),
      );
      final repo = OfferingRepositoryImpl(
        CourseRemoteDataSource(_dio(adapter)),
      );
      final result = await repo.listDirectedOfferings(page: 1, pageSize: 100);
      expect(okValue(result).items.single.offeringId, 'o1');
      expect(adapter.requests.single.path, '/api/director/offerings');
    });
  });

  group('grades repository: PATCH', () {
    late ScriptedAdapter adapter;
    late GradeRepositoryImpl repo;

    setUp(() {
      adapter = ScriptedAdapter(
        (r) => Reply(200, jsonEncode(_gradeJson()), {
          'etag': ['"200"'],
        }),
      );
      repo = GradeRepositoryImpl(GradeRemoteDataSource(_dio(adapter)));
    });

    test(
      'editPublished is a PATCH with If-Match and only changed keys',
      () async {
        final result = await repo.editPublished(
          'o 1',
          's/1',
          etag: '"12345"',
          edit: const GradeEdit(mark: 90),
        );
        final grade = okValue(result);
        expect(grade.etag, '"200"');
        expect(grade.status, GradeStatus.published);
        final request = adapter.requests.single;
        expect(request.method, 'PATCH');
        expect(request.path, '/api/offerings/o%201/submissions/s%2F1/grade');
        // The etag goes out exactly as received, quotes included.
        expect(request.header('If-Match'), '"12345"');
        expect(jsonDecode(request.body), {'mark': 90.0});
        expect((jsonDecode(request.body) as Map).containsKey('etag'), isFalse);
      },
    );

    test('a cleared feedback is sent as an empty string', () async {
      await repo.editPublished(
        'o1',
        's1',
        etag: '"1"',
        edit: const GradeEdit(feedback: ''),
      );
      expect(jsonDecode(adapter.requests.single.body), {'feedback': ''});
    });

    test(
      'the new etag comes from the ETag header when the body has none',
      () async {
        final noEtag = Map<String, Object?>.of(_gradeJson())..remove('etag');
        final repo2 = GradeRepositoryImpl(
          GradeRemoteDataSource(
            _dio(
              ScriptedAdapter(
                (r) => Reply(200, jsonEncode(noEtag), {
                  'etag': ['"777"'],
                }),
              ),
            ),
          ),
        );
        final result = await repo2.editPublished(
          'o1',
          's1',
          etag: '"1"',
          edit: const GradeEdit(mark: 1),
        );
        expect(okValue(result).etag, '"777"');
      },
    );

    test('the error codes map to failures with their code', () async {
      Future<Failure> failWith(int status, String? code) async {
        final r = GradeRepositoryImpl(
          GradeRemoteDataSource(
            _dio(
              ScriptedAdapter(
                (_) => Reply(
                  status,
                  code == null ? '' : '{"status":$status,"code":"$code"}',
                ),
              ),
            ),
          ),
        );
        return errFailure(
          await r.editPublished(
            'o1',
            's1',
            etag: '"1"',
            edit: const GradeEdit(mark: 1),
          ),
        );
      }

      expect(
        await failWith(409, 'grade.version_conflict'),
        const ConflictFailure(code: 'grade.version_conflict'),
      );
      expect(
        await failWith(409, 'grade.not_published'),
        const ConflictFailure(code: 'grade.not_published'),
      );
      expect(
        await failWith(428, 'grade.if_match_required'),
        const PreconditionRequiredFailure(code: 'grade.if_match_required'),
      );
      expect(await failWith(404, null), const NotFoundFailure());
      expect(await failWith(403, null), const ForbiddenFailure());
    });
  });

  group('director rules match the backend', () {
    test('limits', () {
      expect(courseCodeMaxLength, 20);
      expect(courseTitleMaxLength, 200);
      expect(courseDescriptionMaxLength, 4000);
      expect(defaultPassingGrade, 50);
      // The only two terms the backend accepts.
      expect(
        [for (final s in Semester.values) s.apiName],
        ['Semester 1', 'Semester 2'],
      );
    });

    test('validators for the forms', () {
      expect(Validators.courseCode('CS101'), isNull);
      expect(Validators.courseCode('cs101'), isNotNull);
      expect(Validators.courseCode('C'), isNotNull);
      expect(Validators.credits('120'), isNull);
      expect(Validators.credits('0'), isNotNull);
      expect(Validators.credits('121'), isNotNull);
      expect(Validators.academicYear('2026/27'), isNull);
      expect(Validators.academicYear('2026/28'), isNotNull);
      expect(Validators.academicYear('2099/00'), isNull);
      expect(Validators.passingGrade('50'), isNull);
      expect(Validators.passingGrade('0'), isNull);
      expect(Validators.passingGrade('100'), isNull);
      expect(Validators.passingGrade('100.5'), isNotNull);
      expect(Validators.passingGrade('-1'), isNotNull);
      expect(Validators.passingGrade('abc'), isNotNull);
      expect(Validators.passingGrade('50.123'), isNotNull);
    });
  });
}

/// A directed offering as the server sends it.
abstract final class DirectedOfferingDtoForTest {
  static const json = {
    'id': 'o1',
    'courseId': 'c1',
    'courseCode': 'CS101',
    'courseTitle': 'Intro',
    'academicYear': '2026/27',
    'term': 'Semester 1',
    'startDate': '2026-09-15',
    'endDate': '2026-12-15',
    'passingGrade': 55,
    'weekCount': 12,
    'weeks': [
      {'number': 1, 'startDate': '2026-09-15', 'endDate': '2026-09-21'},
      {'number': 2, 'startDate': '2026-09-22', 'endDate': '2026-09-28'},
    ],
  };
}
