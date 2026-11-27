import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/offering_announcement_repository.dart';
import '../datasources/announcement_remote_data_source.dart';

class OfferingAnnouncementRepositoryImpl
    implements OfferingAnnouncementRepository {
  OfferingAnnouncementRepositoryImpl(this._remote);

  final AnnouncementRemoteDataSource _remote;

  @override
  Future<Result<Paged<Announcement>>> list(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.listForOffering(offeringId, page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<Announcement>> create(
    String offeringId, {
    required String title,
    required String body,
  }) => guard(
    () async => (await _remote.createForOffering(
      offeringId,
      title: title,
      body: body,
    )).toEntity(),
  );

  @override
  Future<Result<void>> delete(String offeringId, String announcementId) =>
      guard(() => _remote.deleteForOffering(offeringId, announcementId));
}
