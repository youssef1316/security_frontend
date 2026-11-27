import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/network/api_paths.dart';
import 'package:frontend/features/grades/data/datasources/grade_remote_data_source.dart';
import 'package:frontend/features/grades/data/models/student_grade_dto.dart';
import 'package:frontend/features/grades/data/repositories/grade_repository_impl.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import '../student_support.dart';

Map<String, Object?> _json({Object? mark = 85.5, String? feedback = 'Good'}) =>
    {
      'submissionId': 's1',
      'offeringId': 'o1',
      'assignmentId': 'a1',
      'assignmentTitle': 'Essay',
      'attemptNo': 2,
      'mark': mark,
      'maxMark': 100,
      'feedback': feedback,
      'releasedAt': '2026-11-25T10:00:00+00:00',
    };

void main() {
  test('StudentGradeDto reads the exact backend fields', () {
    final grade = StudentGradeDto.fromJson(_json()).toEntity();
    expect(grade.submissionId, 's1');
    expect(grade.offeringId, 'o1');
    expect(grade.assignmentId, 'a1');
    expect(grade.assignmentTitle, 'Essay');
    expect(grade.attemptNo, 2);
    expect(grade.mark, 85.5);
    expect(grade.maxMark, 100.0);
    expect(grade.feedback, 'Good');
    expect(grade.releasedAt, DateTime.utc(2026, 11, 25, 10));
  });

  test('a whole-number mark and a null feedback are fine', () {
    final grade = StudentGradeDto.fromJson(
      _json(mark: 70, feedback: null),
    ).toEntity();
    expect(grade.mark, 70.0);
    expect(grade.feedback, isNull);
  });

  test('the repository reads the grades path and maps failures', () async {
    final dio = Dio(
      BaseOptions(
        baseUrl: 'http://localhost:5080',
        validateStatus: (s) => s != null && s >= 200 && s < 300,
      ),
    );
    final adapter = DioAdapter(dio: dio);
    final repo = GradeRepositoryImpl(GradeRemoteDataSource(dio));
    adapter.onGet(
      ApiPaths.studentGrades(page: 1, pageSize: 20),
      (server) => server.reply(200, {
        'items': [_json()],
        'page': 1,
        'pageSize': 20,
        'totalCount': 1,
        'totalPages': 1,
      }),
    );
    final page = okValue(await repo.listMine(page: 1, pageSize: 20));
    expect(page.items.single.mark, 85.5);

    adapter.onGet(ApiPaths.studentGrades(), (server) => server.reply(403, ''));
    expect(errFailure(await repo.listMine()), const ForbiddenFailure());
  });
}
