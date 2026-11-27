import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/announcement.dart';
import '../repositories/offering_announcement_repository.dart';

class ListOfferingAnnouncements {
  const ListOfferingAnnouncements(this._repo);

  final OfferingAnnouncementRepository _repo;

  Future<Result<Paged<Announcement>>> call(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => _repo.list(offeringId, page: page, pageSize: pageSize);
}
