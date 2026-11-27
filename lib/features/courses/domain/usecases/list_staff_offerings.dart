import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/offering_summary.dart';
import '../repositories/offering_repository.dart';

class ListStaffOfferings {
  const ListStaffOfferings(this._repo);

  final OfferingRepository _repo;

  Future<Result<Paged<OfferingSummary>>> call({int? page, int? pageSize}) =>
      _repo.listStaffOfferings(page: page, pageSize: pageSize);
}
