import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/login_attempt.dart';
import '../entities/report_queries.dart';
import '../repositories/security_repository.dart';

class ListLoginAttempts {
  const ListLoginAttempts(this._repo);

  final SecurityRepository _repo;

  Future<Result<Paged<LoginAttempt>>> call(
    LoginAttemptQuery query, {
    required int page,
    required int pageSize,
  }) => _repo.loginAttempts(query, page: page, pageSize: pageSize);
}
