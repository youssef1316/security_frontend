import '../../../../core/error/result.dart';
import '../repositories/offering_announcement_repository.dart';

class DeleteOfferingAnnouncement {
  const DeleteOfferingAnnouncement(this._repo);

  final OfferingAnnouncementRepository _repo;

  Future<Result<void>> call(String offeringId, String announcementId) =>
      _repo.delete(offeringId, announcementId);
}
