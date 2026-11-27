import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/network/api_paths.dart';
import 'package:frontend/features/announcements/data/datasources/announcement_remote_data_source.dart';
import 'package:frontend/features/announcements/data/repositories/offering_announcement_repository_impl.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import '../student_support.dart';

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late OfferingAnnouncementRepositoryImpl repo;

  setUp(() {
    dio = Dio(
      BaseOptions(
        baseUrl: 'http://localhost:5080',
        validateStatus: (s) => s != null && s >= 200 && s < 300,
      ),
    );
    adapter = DioAdapter(dio: dio);
    repo = OfferingAnnouncementRepositoryImpl(
      AnnouncementRemoteDataSource(dio),
    );
  });

  test('reads the offering announcements path and maps the page', () async {
    adapter.onGet(
      ApiPaths.offeringAnnouncements('o1', page: 1, pageSize: 20),
      (server) => server.reply(200, {
        'items': [
          {
            'id': 'a1',
            'offeringId': 'o1',
            'title': 'Hello',
            'body': '<b>x</b>',
            'authorName': 'Dr. A',
            'publishedAt': '2026-11-02T10:00:00+00:00',
          },
        ],
        'page': 1,
        'pageSize': 20,
        'totalCount': 1,
        'totalPages': 1,
      }),
    );
    final page = okValue(await repo.list('o1', page: 1, pageSize: 20));
    expect(page.items.single.offeringId, 'o1');
    expect(page.items.single.body, '<b>x</b>');
    expect(page.items.single.publishedAt, DateTime.utc(2026, 11, 2, 10));
  });

  test('404 is a NotFoundFailure', () async {
    adapter.onGet(
      ApiPaths.offeringAnnouncements('o9'),
      (server) => server.reply(404, ''),
    );
    expect(errFailure(await repo.list('o9')), const NotFoundFailure());
  });
}
