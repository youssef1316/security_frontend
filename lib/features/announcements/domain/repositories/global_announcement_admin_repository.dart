import '../../../../core/error/result.dart';
import '../entities/announcement.dart';

/// The System Admin's write routes for global announcements. Reading the list
/// is [AnnouncementRepository.listGlobal].
abstract interface class GlobalAnnouncementAdminRepository {
  /// `POST /api/announcements/global` with `{title, body}`.
  Future<Result<Announcement>> create({
    required String title,
    required String body,
  });

  /// `DELETE /api/announcements/global/{announcementId}` (soft delete).
  Future<Result<void>> delete(String announcementId);
}
