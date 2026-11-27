import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../courses/domain/bounded_paging.dart';
import '../entities/admin_offering.dart';
import '../repositories/students_admin_repository.dart';

/// Finds one offering in the Students Admin list (there is no "get one
/// offering" route). The search is bounded ([boundedMaxPages] pages of
/// [boundedPageSize]). A missing offering is a [NotFoundFailure].
class FindAdminOffering {
  const FindAdminOffering(this._repo);

  final StudentsAdminRepository _repo;

  Future<Result<AdminOffering>> call(String offeringId) async {
    final wanted = offeringId.toLowerCase();
    final result = await scanPages<AdminOffering>(
      (page, size) => _repo.listOfferings(page: page, pageSize: size),
      where: (o) => o.id.toLowerCase() == wanted,
      firstOnly: true,
    );
    return switch (result) {
      Ok(:final value) =>
        value.isEmpty
            ? const Err<AdminOffering>(NotFoundFailure())
            : Ok<AdminOffering>(value.first),
      Err(:final failure) => Err<AdminOffering>(failure),
    };
  }
}
