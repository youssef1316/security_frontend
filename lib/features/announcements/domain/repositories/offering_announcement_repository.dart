import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/announcement.dart';

abstract interface class OfferingAnnouncementRepository {
  /// `GET /api/offerings/{offeringId}/announcements`, newest first. Global
  /// announcements are not mixed in.
  Future<Result<Paged<Announcement>>> list(
    String offeringId, {
    int? page,
    int? pageSize,
  });

  /// `POST /api/offerings/{offeringId}/announcements` with `{title, body}`.
  Future<Result<Announcement>> create(
    String offeringId, {
    required String title,
    required String body,
  });

  /// `DELETE /api/offerings/{offeringId}/announcements/{announcementId}`
  /// (soft delete).
  Future<Result<void>> delete(String offeringId, String announcementId);
}
