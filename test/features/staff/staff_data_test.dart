import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/validation/validators.dart';
import 'package:frontend/features/announcements/data/datasources/announcement_remote_data_source.dart';
import 'package:frontend/features/announcements/data/models/announcement_request_dto.dart';
import 'package:frontend/features/announcements/data/repositories/offering_announcement_repository_impl.dart';
import 'package:frontend/features/assignments/data/datasources/assignment_remote_data_source.dart';
import 'package:frontend/features/assignments/data/models/assignment_dto.dart';
import 'package:frontend/features/assignments/data/models/assignment_request_dto.dart';
import 'package:frontend/features/assignments/data/repositories/assignment_repository_impl.dart';
import 'package:frontend/features/assignments/domain/assignment_rules.dart';
import 'package:frontend/features/assignments/domain/entities/assignment_input.dart';
import 'package:frontend/features/courses/data/datasources/course_remote_data_source.dart';
import 'package:frontend/features/courses/data/models/material_dto.dart';
import 'package:frontend/features/courses/data/models/offering_dtos.dart';
import 'package:frontend/features/courses/data/repositories/material_repository_impl.dart';
import 'package:frontend/features/grades/data/datasources/grade_remote_data_source.dart';
import 'package:frontend/features/grades/data/models/bulk_publish_result_dto.dart';
import 'package:frontend/features/grades/data/models/grade_dto.dart';
import 'package:frontend/features/grades/data/models/save_grade_request_dto.dart';
import 'package:frontend/features/grades/data/repositories/grade_repository_impl.dart';
import 'package:frontend/features/grades/domain/entities/grade_input.dart';
import 'package:frontend/features/grades/domain/entities/submission_grade.dart';
import 'package:frontend/features/submissions/data/datasources/submission_remote_data_source.dart';
import 'package:frontend/features/submissions/data/models/staff_submission_dto.dart';
import 'package:frontend/features/submissions/data/repositories/submission_repository_impl.dart';
import 'package:frontend/features/submissions/domain/entities/draft_count.dart';
import 'package:frontend/features/submissions/domain/entities/staff_submission.dart';
import 'package:frontend/features/submissions/domain/usecases/count_draft_grades.dart';

import '../../core/network/support.dart';
import '../student_support.dart';

Dio _dio(ScriptedAdapter adapter) => Dio(
  BaseOptions(
    validateStatus: (s) => s != null && s >= 200 && s < 300,
    contentType: Headers.jsonContentType,
  ),
)..httpClientAdapter = adapter;

Uint8List _bytes(String text) => Uint8List.fromList(text.codeUnits);

Map<String, Object?> _gradeJson({
  String status = 'Draft',
  Object? mark = 80.5,
  String? feedback = 'Good',
  String? releasedAt,
}) => {
  'id': 'g1',
  'submissionId': 's1',
  'mark': mark,
  'feedback': feedback,
  'status': status,
  'gradedBy': 'u-grader',
  'updatedAt': '2026-11-21T09:00:00.25+00:00',
  'releasedAt': releasedAt,
  'etag': '"12345"',
};

Map<String, Object?> _staffJson({Map<String, Object?>? grade}) => {
  'id': 's1',
  'assignmentId': 'a1',
  'studentId': 'st1',
  'studentName': 'Alice <b>Student</b>',
  'studentUniversityId': null,
  'attemptNo': 2,
  'originalFilename': 'essay.pdf',
  'contentType': 'application/pdf',
  'sizeBytes': 4096,
  'sha256': 'ab' * 32,
  'submittedAt': '2026-11-20T08:30:00+00:00',
  'isLate': true,
  'grade': grade,
};

Map<String, Object?> _page(List<Object?> items) => {
  'items': items,
  'page': 1,
  'pageSize': 20,
  'totalCount': items.length,
  'totalPages': 1,
};

const _materialJson =
    '{"id":"m1","offeringId":"o1","title":"Lecture 1",'
    '"contentType":"application/pdf","sizeBytes":12,"sha256":"abcd",'
    '"visibleFrom":null,"createdAt":"2026-10-02T09:00:00+00:00"}';

/// The `name="..."` of every part of a multipart body, in order.
List<String> _partNames(String body) => RegExp(
  r'content-disposition: form-data; name="([^"]*)"',
  caseSensitive: false,
).allMatches(body).map((m) => m.group(1)!).toList();

void main() {
  group('request bodies carry only client-settable fields', () {
    test('the grade PUT body is exactly {mark, feedback}', () {
      final json = SaveGradeRequestDto.fromInput(
        const GradeInput(mark: 87.5, feedback: 'Well done'),
      ).toJson();
      expect(json, {'mark': 87.5, 'feedback': 'Well done'});
      expect(json.keys, unorderedEquals(['mark', 'feedback']));
      // An empty feedback is sent as null, not as an empty string.
      expect(
        SaveGradeRequestDto.fromInput(const GradeInput(mark: 0)).toJson(),
        {'mark': 0.0, 'feedback': null},
      );
    });

    test('the assignment body is exactly {title, instructions, dueAt, '
        'maxMark, isGraded, weightPercent, weekNumber}', () {
      final input = AssignmentInput(
        title: 'Essay',
        instructions: 'Write.',
        dueAt: DateTime.utc(2026, 12, 1, 12),
        maxMark: 99.99,
        isGraded: true,
        weightPercent: 25.5,
        weekNumber: 3,
      );
      final json = AssignmentRequestDto.fromInput(input).toJson();
      expect(
        json.keys,
        unorderedEquals([
          'title',
          'instructions',
          'dueAt',
          'maxMark',
          'isGraded',
          'weightPercent',
          'weekNumber',
        ]),
      );
      expect(json['title'], 'Essay');
      expect(json['instructions'], 'Write.');
      expect(json['dueAt'], '2026-12-01T12:00:00.000Z');
      expect(json['maxMark'], 99.99);
      expect(json['isGraded'], isTrue);
      expect(json['weightPercent'], 25.5);
      expect(json['weekNumber'], 3);
      // A local time is sent as UTC.
      final local = DateTime(2026, 12, 1, 12);
      final sent = AssignmentRequestDto.fromInput(
        AssignmentInput(title: 't', dueAt: local, maxMark: 1),
      ).toJson();
      expect(sent['dueAt'], local.toUtc().toIso8601String());
      expect((sent['dueAt']! as String).endsWith('Z'), isTrue);
      expect(sent['instructions'], isNull);
      // Ungraded: no weight and no week (General), as explicit nulls.
      expect(sent['isGraded'], isFalse);
      expect(sent['weightPercent'], isNull);
      expect(sent['weekNumber'], isNull);
    });

    test('an ungraded assignment never sends a weight', () {
      final json = AssignmentRequestDto.fromInput(
        AssignmentInput(
          title: 't',
          dueAt: DateTime.utc(2026),
          maxMark: 1,
          weightPercent: 30,
        ),
      ).toJson();
      expect(json['isGraded'], isFalse);
      expect(json['weightPercent'], isNull);
    });

    test('the announcement body is exactly {title, body}', () {
      final json = const AnnouncementRequestDto(
        title: 'Hello',
        body: 'World',
      ).toJson();
      expect(json, {'title': 'Hello', 'body': 'World'});
    });

    test('no body has a server-owned field', () {
      const forbidden = [
        'gradedBy',
        'status',
        'uploadedBy',
        'offeringId',
        'etag',
        'id',
        'submissionId',
        'assignmentId',
      ];
      final bodies = [
        const SaveGradeRequestDto(mark: 1, feedback: 'x').toJson(),
        AssignmentRequestDto.fromInput(
          AssignmentInput(title: 't', dueAt: DateTime.utc(2026), maxMark: 1),
        ).toJson(),
        const AnnouncementRequestDto(title: 't', body: 'b').toJson(),
      ];
      for (final body in bodies) {
        for (final key in forbidden) {
          expect(body.containsKey(key), isFalse, reason: key);
        }
      }
    });
  });

  group('response DTOs', () {
    test('GradeDto reads a draft and a published grade', () {
      final draft = GradeDto.fromJson(_gradeJson()).toEntity();
      expect(draft.status, GradeStatus.draft);
      expect(draft.isDraft, isTrue);
      expect(draft.mark, 80.5);
      expect(draft.feedback, 'Good');
      expect(draft.etag, '"12345"');
      expect(draft.releasedAt, isNull);
      expect(draft.updatedAt.isUtc, isTrue);

      final published = GradeDto.fromJson(
        _gradeJson(
          status: 'Published',
          mark: 70,
          feedback: null,
          releasedAt: '2026-11-22T09:00:00+00:00',
        ),
      ).toEntity();
      expect(published.isPublished, isTrue);
      expect(published.mark, 70.0);
      expect(published.releasedAt, DateTime.utc(2026, 11, 22, 9));
    });

    test('an unknown grade status is a failure, never a guess', () {
      expect(
        () => GradeDto.fromJson(_gradeJson(status: 'Weird')).toEntity(),
        throwsFormatException,
      );
    });

    test('StaffSubmissionDto reads the grade or null', () {
      final none = StaffSubmissionDto.fromJson(_staffJson()).toEntity();
      expect(none.studentName, 'Alice <b>Student</b>');
      expect(none.studentUniversityId, isNull);
      expect(none.attemptNo, 2);
      expect(none.isLate, isTrue);
      expect(none.grade, isNull);

      final graded = StaffSubmissionDto.fromJson(
        _staffJson(grade: _gradeJson()),
      ).toEntity();
      expect(graded.grade?.status, GradeStatus.draft);
      expect(graded.grade?.etag, '"12345"');
    });

    test('BulkPublishResultDto reads the exact fields', () {
      final result = BulkPublishResultDto.fromJson({
        'assignmentId': 'a1',
        'publishedCount': 2,
        'submissionIds': ['s1', 's2'],
      }).toEntity();
      expect(result.assignmentId, 'a1');
      expect(result.publishedCount, 2);
      expect(result.submissionIds, ['s1', 's2']);
    });

    test('AssignmentDto reads isGraded, weightPercent and weekNumber', () {
      final json = {
        'id': 'a1',
        'offeringId': 'o1',
        'title': 'Essay',
        'instructions': null,
        'dueAt': '2026-12-01T12:00:00+00:00',
        'maxMark': 100,
        'createdAt': '2026-10-01T09:00:00+00:00',
        'updatedAt': '2026-10-01T09:00:00+00:00',
      };
      final graded = AssignmentDto.fromJson({
        ...json,
        'isGraded': true,
        'weightPercent': 40,
        'weekNumber': 5,
      }).toEntity();
      expect(graded.isGraded, isTrue);
      expect(graded.weightPercent, 40);
      expect(graded.weekNumber, 5);
      final plain = AssignmentDto.fromJson({
        ...json,
        'isGraded': false,
        'weightPercent': null,
        'weekNumber': null,
      }).toEntity();
      expect(plain.isGraded, isFalse);
      expect(plain.weightPercent, isNull);
      expect(plain.weekNumber, isNull);
    });

    test('MaterialDto reads isHidden and weekNumber', () {
      final hidden = MaterialDto.fromJson({
        'id': 'm1',
        'offeringId': 'o1',
        'title': 'L1',
        'contentType': 'application/pdf',
        'sizeBytes': 1,
        'sha256': 'ab',
        'visibleFrom': null,
        'createdAt': '2026-10-02T09:00:00+00:00',
        'isHidden': true,
        'weekNumber': 2,
      }).toEntity();
      expect(hidden.isHidden, isTrue);
      expect(hidden.weekNumber, 2);
      final plain = MaterialDto.fromJson(
        jsonDecode(_materialJson) as Map<String, dynamic>,
      ).toEntity();
      expect(plain.isHidden, isFalse);
      expect(plain.weekNumber, isNull);
    });

    test('StaffOfferingDto keeps the roles', () {
      final o = StaffOfferingDto.fromJson({
        'offeringId': 'o1',
        'courseId': 'c1',
        'courseCode': 'CS101',
        'courseTitle': 'Intro',
        'academicYear': '2026/27',
        'term': 'Autumn',
        'startDate': '2026-09-01',
        'endDate': '2027-01-15',
        'roles': ['TA', 'Lecturer'],
      }).toEntity();
      expect(o.roles, ['TA', 'Lecturer']);
    });
  });

  group('materials repository', () {
    late ScriptedAdapter adapter;
    late MaterialRepositoryImpl repo;

    setUp(() {
      adapter = ScriptedAdapter((r) {
        if (r.method == 'DELETE') return const Reply(204);
        return const Reply(201, _materialJson);
      });
      repo = MaterialRepositoryImpl(CourseRemoteDataSource(_dio(adapter)));
    });

    test('FormData: title and visibleFrom are fields, one file part', () {
      final form = buildMaterialUploadForm(
        title: '  Week 1  ',
        visibleFrom: DateTime.utc(2026, 12, 1, 9),
        filename: 'w1.pdf',
        bytes: _bytes('%PDF-1.4'),
      );
      expect(form.fields.map((e) => e.key), ['title', 'visibleFrom', 'hidden']);
      expect(form.fields[0].value, 'Week 1');
      expect(form.fields[1].value, '2026-12-01T09:00:00.000Z');
      expect(form.fields[2].value, 'false');
      expect(form.files, hasLength(1));
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'w1.pdf');
    });

    test('FormData leaves out an empty title, a missing date and no week', () {
      final form = buildMaterialUploadForm(
        title: '   ',
        visibleFrom: null,
        filename: 'w1.pdf',
        bytes: _bytes('x'),
      );
      // Only the hidden flag is always sent.
      expect(form.fields.map((e) => '${e.key}=${e.value}'), ['hidden=false']);
      expect(form.files, hasLength(1));
    });

    test('FormData sends hidden and week as text fields before the file', () {
      final form = buildMaterialUploadForm(
        title: 'T',
        hidden: true,
        week: 4,
        filename: 'w1.pdf',
        bytes: _bytes('x'),
      );
      expect(form.fields.map((e) => '${e.key}=${e.value}'), [
        'title=T',
        'hidden=true',
        'week=4',
      ]);
      expect(form.files.single.key, 'file');
    });

    test('a local visibleFrom is sent as UTC', () {
      final local = DateTime(2026, 12, 1, 9, 30);
      final form = buildMaterialUploadForm(
        visibleFrom: local,
        filename: 'a.pdf',
        bytes: _bytes('x'),
      );
      final date = form.fields.firstWhere((e) => e.key == 'visibleFrom');
      expect(date.value, local.toUtc().toIso8601String());
      expect(date.value.endsWith('Z'), isTrue);
    });

    test(
      'the request writes the fields before the file, nothing after',
      () async {
        final result = await repo.upload(
          'o 1',
          title: 'Week 1',
          visibleFrom: DateTime.utc(2026, 12, 1, 9),
          hidden: true,
          week: 3,
          filename: 'w1.pdf',
          bytes: _bytes('%PDF-1.4 content'),
        );
        expect(okValue(result).id, 'm1');
        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/api/offerings/o%201/materials');
        expect(
          request.header('content-type'),
          startsWith('multipart/form-data; boundary='),
        );
        // The text fields first, then the file: the order the server needs.
        expect(_partNames(request.body), [
          'title',
          'visibleFrom',
          'hidden',
          'week',
          'file',
        ]);
        final file = request.body.indexOf('name="file"');
        for (final name in ['title', 'visibleFrom', 'hidden', 'week']) {
          expect(request.body.indexOf('name="$name"'), lessThan(file));
        }
        // Exactly one file part, and only the closing boundary follows it.
        expect(RegExp('filename=').allMatches(request.body), hasLength(1));
        final afterFile = request.body.substring(
          request.body.indexOf('%PDF-1.4 content') + '%PDF-1.4 content'.length,
        );
        expect(afterFile.trim(), matches(RegExp(r'^--[-\w]+--$')));
      },
    );

    test('with no fields the body has the file part only', () async {
      await repo.upload('o1', filename: 'w.pdf', bytes: _bytes('x'));
      // Only the hidden flag is always sent.
      expect(_partNames(adapter.requests.single.body), ['hidden', 'file']);
    });

    test('setVisibility is a PATCH with exactly {hidden}', () async {
      final result = await repo.setVisibility('o 1', 'm/1', hidden: true);
      expect(result, isA<Ok<void>>());
      final request = adapter.requests.single;
      expect(request.method, 'PATCH');
      expect(request.path, '/api/offerings/o%201/materials/m%2F1/visibility');
      expect(jsonDecode(request.body), {'hidden': true});
    });

    test('delete uses DELETE on the encoded path', () async {
      final result = await repo.delete('o 1', 'm/1');
      expect(result, isA<Object>());
      final request = adapter.requests.single;
      expect(request.method, 'DELETE');
      expect(request.path, '/api/offerings/o%201/materials/m%2F1');
    });

    test('errors map to failures (400 code, 413, 429, 403, 404)', () async {
      Future<Failure> failWith(Reply reply, {bool delete = false}) async {
        final a = ScriptedAdapter((_) => reply);
        final r = MaterialRepositoryImpl(CourseRemoteDataSource(_dio(a)));
        final result = delete
            ? await r.delete('o1', 'm1')
            : await r.upload('o1', filename: 'a.pdf', bytes: _bytes('x'));
        return errFailure(result);
      }

      expect(
        await failWith(
          const Reply(
            400,
            '{"status":400,"code":"upload.single_file_only","errors":{}}',
          ),
        ),
        const ValidationFailure({}, code: 'upload.single_file_only'),
      );
      expect(
        await failWith(const Reply(413)),
        const ValidationFailure({
          'file': ['File is too large (max 25 MB).'],
        }, code: 'upload.too_large'),
      );
      expect(await failWith(const Reply(429)), isA<RateLimitedFailure>());
      expect(await failWith(const Reply(403)), const ForbiddenFailure());
      expect(
        await failWith(const Reply(404), delete: true),
        const NotFoundFailure(),
      );
    });
  });

  group('assignments repository', () {
    late ScriptedAdapter adapter;
    late AssignmentRepositoryImpl repo;
    final input = AssignmentInput(
      title: 'Essay',
      dueAt: DateTime.utc(2026, 12, 1, 12),
      maxMark: 100,
    );

    setUp(() {
      adapter = ScriptedAdapter(
        (r) => Reply(
          r.method == 'POST' ? 201 : 200,
          jsonEncode({
            'id': 'a1',
            'offeringId': 'o1',
            'title': 'Essay',
            'instructions': null,
            'dueAt': '2026-12-01T12:00:00+00:00',
            'maxMark': 100,
            'createdAt': '2026-10-01T00:00:00+00:00',
            'updatedAt': '2026-10-01T00:00:00+00:00',
          }),
        ),
      );
      repo = AssignmentRepositoryImpl(
        AssignmentRemoteDataSource(_dio(adapter)),
      );
    });

    test('create is a POST with the seven fields', () async {
      final result = await repo.create('o 1', input);
      expect(okValue(result).id, 'a1');
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/offerings/o%201/assignments');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(
        body.keys,
        unorderedEquals([
          'title',
          'instructions',
          'dueAt',
          'maxMark',
          'isGraded',
          'weightPercent',
          'weekNumber',
        ]),
      );
      expect(body['dueAt'], '2026-12-01T12:00:00.000Z');
      expect(body['instructions'], isNull);
    });

    test('update is a PUT on the assignment path', () async {
      await repo.update('o1', 'a/1', input);
      final request = adapter.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/api/offerings/o1/assignments/a%2F1');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['title'], 'Essay');
    });

    test('a 400 keeps the field errors, a 404 is not found', () async {
      final bad = AssignmentRepositoryImpl(
        AssignmentRemoteDataSource(
          _dio(
            ScriptedAdapter(
              (_) => const Reply(
                400,
                '{"status":400,"errors":{"maxMark":["bad"]}}',
              ),
            ),
          ),
        ),
      );
      expect(
        errFailure(await bad.create('o1', input)),
        const ValidationFailure({
          'maxMark': ['bad'],
        }),
      );
      final gone = AssignmentRepositoryImpl(
        AssignmentRemoteDataSource(
          _dio(ScriptedAdapter((_) => const Reply(404))),
        ),
      );
      expect(
        errFailure(await gone.update('o1', 'a1', input)),
        const NotFoundFailure(),
      );
    });
  });

  group('announcements repository', () {
    test('create is a POST with {title, body}, delete is a DELETE', () async {
      final adapter = ScriptedAdapter((r) {
        if (r.method == 'DELETE') return const Reply(204);
        return const Reply(
          201,
          '{"id":"an1","offeringId":"o1","title":"T","body":"B",'
          '"authorName":"X","publishedAt":"2026-11-22T10:00:00+00:00"}',
        );
      });
      final repo = OfferingAnnouncementRepositoryImpl(
        AnnouncementRemoteDataSource(_dio(adapter)),
      );
      final created = await repo.create('o 1', title: 'T', body: 'B');
      expect(okValue(created).id, 'an1');
      final post = adapter.requests.first;
      expect(post.method, 'POST');
      expect(post.path, '/api/offerings/o%201/announcements');
      expect(jsonDecode(post.body), {'title': 'T', 'body': 'B'});

      await repo.delete('o1', 'an 1');
      final delete = adapter.requests.last;
      expect(delete.method, 'DELETE');
      expect(delete.path, '/api/offerings/o1/announcements/an%201');
    });
  });

  group('grades repository', () {
    late ScriptedAdapter adapter;
    late GradeRepositoryImpl repo;

    setUp(() {
      adapter = ScriptedAdapter((r) {
        if (r.path.endsWith('/grades/publish')) {
          return const Reply(
            200,
            '{"assignmentId":"a1","publishedCount":3,'
            '"submissionIds":["s1","s2","s3"]}',
          );
        }
        return Reply(
          200,
          jsonEncode(
            _gradeJson(
              status: r.path.endsWith('/publish') ? 'Published' : 'Draft',
            ),
          ),
        );
      });
      repo = GradeRepositoryImpl(GradeRemoteDataSource(_dio(adapter)));
    });

    test('saveDraft is a PUT with exactly {mark, feedback}', () async {
      final result = await repo.saveDraft(
        'o 1',
        's/1',
        const GradeInput(mark: 80.5, feedback: 'Good'),
      );
      expect(okValue(result).isDraft, isTrue);
      final request = adapter.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/api/offerings/o%201/submissions/s%2F1/grade');
      expect(jsonDecode(request.body), {'mark': 80.5, 'feedback': 'Good'});
    });

    test(
      'publishAll is a POST on the assignment and reads the count',
      () async {
        final result = await repo.publishAll('o1', 'a 1');
        final value = okValue(result);
        expect(value.publishedCount, 3);
        expect(value.submissionIds, ['s1', 's2', 's3']);
        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(
          request.path,
          '/api/offerings/o1/assignments/a%201/grades/publish',
        );
        expect(request.body, isEmpty);
      },
    );

    test('409 codes map to ConflictFailure with the code', () async {
      Future<Failure> failWith(String code) async {
        final r = GradeRepositoryImpl(
          GradeRemoteDataSource(
            _dio(
              ScriptedAdapter(
                (_) => Reply(409, '{"status":409,"code":"$code"}'),
              ),
            ),
          ),
        );
        return errFailure(
          await r.saveDraft('o1', 's1', const GradeInput(mark: 1)),
        );
      }

      expect(
        await failWith('grade.published_locked'),
        const ConflictFailure(code: 'grade.published_locked'),
      );
    });
  });

  group('staff submissions repository', () {
    test('lists from the assignment path with the grade', () async {
      final adapter = ScriptedAdapter(
        (_) => Reply(
          200,
          jsonEncode(_page([_staffJson(grade: _gradeJson()), _staffJson()])),
        ),
      );
      final repo = SubmissionRepositoryImpl(
        SubmissionRemoteDataSource(_dio(adapter)),
      );
      final page = okValue(
        await repo.listForAssignment('o 1', 'a 1', page: 2, pageSize: 20),
      );
      expect(page.items, hasLength(2));
      expect(page.items.first.grade?.isDraft, isTrue);
      expect(page.items.last.grade, isNull);
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(
        request.path,
        '/api/offerings/o%201/assignments/a%201/submissions',
      );
    });
  });

  group('CountDraftGrades', () {
    List<StaffSubmission> make(int n, {int drafts = 0}) => [
      for (var i = 0; i < n; i++)
        staffSubmission(
          's$i',
          grade: i < drafts
              ? submissionGrade('s$i')
              : (i.isEven
                    ? submissionGrade('s$i', status: GradeStatus.published)
                    : null),
        ),
    ];

    test('counts only the drafts', () async {
      final repo = FakeSubmissionRepository()..staffItems = make(5, drafts: 2);
      final result = await CountDraftGrades(repo)('o1', 'a1');
      // s3 has no grade at all (s2 and s4 are published).
      expect(okValue(result), const DraftCount(count: 2, ungraded: 1));
    });

    test('reads many pages of 100', () async {
      final repo = FakeSubmissionRepository()
        ..staffItems = make(250, drafts: 250);
      final result = await CountDraftGrades(repo)('o1', 'a1');
      expect(okValue(result), const DraftCount(count: 250));
      expect(repo.staffCalls, ['1 100', '2 100', '3 100']);
    });

    test('stops after 10 pages and says "at least"', () async {
      final repo = FakeSubmissionRepository()
        ..staffItems = make(1500, drafts: 1500);
      final result = await CountDraftGrades(repo)('o1', 'a1');
      expect(okValue(result), const DraftCount(count: 1000, atLeast: true));
      expect(repo.staffCalls, hasLength(10));
    });

    test('exactly 10 pages is a complete count', () async {
      final repo = FakeSubmissionRepository()
        ..staffItems = make(1000, drafts: 1000);
      final result = await CountDraftGrades(repo)('o1', 'a1');
      expect(okValue(result), const DraftCount(count: 1000));
    });

    test('the first failure ends the scan', () async {
      final repo = FakeSubmissionRepository()
        ..staffFailure = const ForbiddenFailure();
      final result = await CountDraftGrades(repo)('o1', 'a1');
      expect(errFailure(result), const ForbiddenFailure());
    });
  });

  group('validators for staff forms', () {
    test('Validators.mark with the assignment maximum', () {
      expect(Validators.mark('0', max: 50), isNull);
      expect(Validators.mark('50', max: 50), isNull);
      expect(Validators.mark('49.99', max: 50), isNull);
      expect(Validators.mark('50.01', max: 50), 'Must be between 0 and 50');
      expect(Validators.mark('-1', max: 50), 'Must be between 0 and 50');
      expect(Validators.mark('12.345', max: 50), 'At most 2 decimal places');
      expect(Validators.mark('abc', max: 50), 'Enter a number');
      expect(Validators.mark('', max: 50), 'Enter a number');
      expect(Validators.mark('7.5', max: 7.5), isNull);
      expect(Validators.mark('7.51', max: 7.5), 'Must be between 0 and 7.5');
    });

    test('Validators.maxMark boundaries', () {
      expect(Validators.maxMark('0.01'), isNull);
      expect(Validators.maxMark('999.99'), isNull);
      expect(Validators.maxMark('100'), isNull);
      expect(Validators.maxMark('0'), isNotNull);
      expect(Validators.maxMark('-5'), isNotNull);
      expect(Validators.maxMark('1000'), isNotNull);
      expect(Validators.maxMark('999.991'), isNotNull);
      expect(Validators.maxMark('1.234'), 'At most 2 decimal places');
      expect(Validators.maxMark('1e3'), 'Enter a number');
      expect(Validators.maxMark(''), 'Enter a number');
    });

    test('dueAtError allows 2000 to 2100 and nothing else', () {
      expect(dueAtError(null), isNotNull);
      expect(dueAtError(DateTime.utc(2000)), isNull);
      expect(dueAtError(DateTime.utc(2026, 12, 1, 12)), isNull);
      expect(dueAtError(DateTime.utc(2100)), isNull);
      expect(dueAtError(DateTime.utc(1999, 12, 31, 23, 59)), isNotNull);
      expect(dueAtError(DateTime.utc(2100, 1, 1, 0, 1)), isNotNull);
      expect(dueAtError(DateTime.utc(1)), isNotNull);
      expect(dueAtError(DateTime.utc(9999)), isNotNull);
    });

    test('the field limits match the backend', () {
      expect(assignmentTitleMaxLength, 200);
      expect(assignmentInstructionsMaxLength, 8000);
    });
  });
}
