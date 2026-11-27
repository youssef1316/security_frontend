import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/announcement.dart';

abstract interface class AnnouncementRepository {
  /// `GET /api/announcements/global`, newest first.
  Future<Result<Paged<Announcement>>> listGlobal({int? page, int? pageSize});
}
