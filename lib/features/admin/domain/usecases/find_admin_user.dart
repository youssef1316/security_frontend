import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../courses/domain/bounded_paging.dart';
import '../admin_rules.dart';
import '../entities/admin_user.dart';
import '../repositories/admin_repository.dart';

/// Finds one user in the System Admin list (there is no "get one user"
/// route). The search is bounded ([boundedMaxPages] pages of
/// [boundedPageSize]). A missing user is a [NotFoundFailure].
///
/// With an [emailHint] (the email of a user already loaded) the list is first
/// searched with `q=email`, which is one short request. If that finds nothing
/// the bounded scan runs.
class FindAdminUser {
  const FindAdminUser(this._repo);

  final AdminRepository _repo;

  Future<Result<AdminUser>> call(String userId, {String? emailHint}) async {
    final wanted = userId.toLowerCase();
    bool isWanted(AdminUser u) => u.id.toLowerCase() == wanted;

    final hint = emailHint?.trim();
    if (hint != null && hint.isNotEmpty && checkUserQuery(hint) == null) {
      final hinted = await scanPages<AdminUser>(
        (page, size) =>
            _repo.listUsers(query: hint, page: page, pageSize: size),
        where: isWanted,
        firstOnly: true,
        maxPages: 2,
      );
      switch (hinted) {
        case Ok(:final value) when value.isNotEmpty:
          return Ok<AdminUser>(value.first);
        case Err(:final failure):
          return Err<AdminUser>(failure);
        case Ok():
          break;
      }
    }

    final result = await scanPages<AdminUser>(
      (page, size) => _repo.listUsers(page: page, pageSize: size),
      where: isWanted,
      firstOnly: true,
    );
    return switch (result) {
      Ok(:final value) =>
        value.isEmpty
            ? const Err<AdminUser>(NotFoundFailure())
            : Ok<AdminUser>(value.first),
      Err(:final failure) => Err<AdminUser>(failure),
    };
  }
}
