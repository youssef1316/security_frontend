import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../bounded_paging.dart';
import '../entities/offering_summary.dart';
import '../repositories/offering_repository.dart';

/// Finds one offering in the list the user came from (there is no "get one
/// offering" route). The student list is searched for students, the staff list
/// for TA and Lecturer, the directed list for a Course Director. The search is bounded ([boundedMaxPages] pages of
/// [boundedPageSize]). A missing offering is a [NotFoundFailure].
class FindOfferingSummary {
  const FindOfferingSummary(this._repo);

  final OfferingRepository _repo;

  Future<Result<OfferingSummary>> call(
    String offeringId, {
    required bool staff,
    bool director = false,
  }) async {
    final wanted = offeringId.toLowerCase();
    final result = await scanPages<OfferingSummary>(
      (page, size) => director
          ? _repo.listDirectedOfferings(page: page, pageSize: size)
          : staff
          ? _repo.listStaffOfferings(page: page, pageSize: size)
          : _repo.listStudentOfferings(page: page, pageSize: size),
      where: (o) => o.offeringId.toLowerCase() == wanted,
      firstOnly: true,
    );
    return switch (result) {
      Ok(:final value) =>
        value.isEmpty
            ? const Err<OfferingSummary>(NotFoundFailure())
            : Ok<OfferingSummary>(value.first),
      Err(:final failure) => Err<OfferingSummary>(failure),
    };
  }
}
