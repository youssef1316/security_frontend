import '../../../../core/error/result.dart';
import '../entities/announcement.dart';
import '../repositories/global_announcement_admin_repository.dart';

class CreateGlobalAnnouncement {
  const CreateGlobalAnnouncement(this._repo);

  final GlobalAnnouncementAdminRepository _repo;

  Future<Result<Announcement>> call({
    required String title,
    required String body,
  }) => _repo.create(title: title, body: body);
}
