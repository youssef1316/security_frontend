import '../../../../core/error/result.dart';
import '../entities/user_session.dart';

abstract interface class AccountRepository {
  /// `GET /api/me/sessions`.
  Future<Result<List<UserSession>>> listMySessions();

  /// `DELETE /api/me/sessions/{id}`.
  Future<Result<void>> revokeSession(String id);
}
