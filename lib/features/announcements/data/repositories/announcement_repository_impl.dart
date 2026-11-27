import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../../../core/network/paged.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/announcement_repository.dart';
import '../datasources/announcement_remote_data_source.dart';

class AnnouncementRepositoryImpl implements AnnouncementRepository {
  AnnouncementRepositoryImpl(this._remote);

  final AnnouncementRemoteDataSource _remote;

  @override
  Future<Result<Paged<Announcement>>> listGlobal({int? page, int? pageSize}) =>
      guard(() async {
        final dto = await _remote.listGlobal(page: page, pageSize: pageSize);
        return Paged<Announcement>(
          items: [for (final item in dto.items) item.toEntity()],
          page: dto.page,
          pageSize: dto.pageSize,
          totalCount: dto.totalCount,
          totalPages: dto.totalPages,
        );
      });
}
