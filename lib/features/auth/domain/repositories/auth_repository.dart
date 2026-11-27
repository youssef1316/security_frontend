import '../../../../core/error/result.dart';
import '../entities/app_user.dart';

abstract interface class AuthRepository {
  /// Signs in (FD3). The CSRF token is replaced by the one in the response.
  Future<Result<AppUser>> login(String email, String password);

  /// `GET /api/me`.
  Future<Result<AppUser>> currentUser();

  /// `POST /api/auth/logout`. The caller ignores the result.
  Future<Result<void>> logout();

  /// `POST /api/me/password`. `204` means the server revoked the other
  /// sessions.
  Future<Result<void>> changePassword(
    String currentPassword,
    String newPassword,
  );
}
