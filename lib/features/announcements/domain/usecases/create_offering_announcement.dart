import '../../../../core/error/result.dart';
import '../entities/announcement.dart';
import '../repositories/offering_announcement_repository.dart';

class CreateOfferingAnnouncement {
  const CreateOfferingAnnouncement(this._repo);

  final OfferingAnnouncementRepository _repo;

  Future<Result<Announcement>> call(
    String offeringId, {
    required String title,
    required String body,
  }) => _repo.create(offeringId, title: title, body: body);
}
