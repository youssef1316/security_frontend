import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/global_announcement_admin_repository.dart';
import '../datasources/announcement_remote_data_source.dart';

class GlobalAnnouncementAdminRepositoryImpl
    implements GlobalAnnouncementAdminRepository {
  GlobalAnnouncementAdminRepositoryImpl(this._remote);

  final AnnouncementRemoteDataSource _remote;

  @override
  Future<Result<Announcement>> create({
    required String title,
    required String body,
  }) => guard(
    () async =>
        (await _remote.createGlobal(title: title, body: body)).toEntity(),
  );

  @override
  Future<Result<void>> delete(String announcementId) =>
      guard(() => _remote.deleteGlobal(announcementId));
}
