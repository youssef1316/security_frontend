import '../../../../core/error/result.dart';
import '../repositories/global_announcement_admin_repository.dart';

class DeleteGlobalAnnouncement {
  const DeleteGlobalAnnouncement(this._repo);

  final GlobalAnnouncementAdminRepository _repo;

  Future<Result<void>> call(String announcementId) =>
      _repo.delete(announcementId);
}
