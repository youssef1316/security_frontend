import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/announcement.dart';
import '../repositories/announcement_repository.dart';

class ListGlobalAnnouncements {
  const ListGlobalAnnouncements(this._repo);

  final AnnouncementRepository _repo;

  Future<Result<Paged<Announcement>>> call({int? page, int? pageSize}) =>
      _repo.listGlobal(page: page, pageSize: pageSize);
}
