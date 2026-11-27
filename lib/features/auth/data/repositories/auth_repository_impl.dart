import '../../../../core/error/result.dart';
import '../../../../core/network/csrf_interceptor.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/login_dtos.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote, this._csrf);

  final AuthRemoteDataSource _remote;
  final CsrfInterceptor _csrf;

  /// FD3: forget the old token, POST the login (the interceptor fetches a
  /// token while signed out), then keep the token from the response. The
  /// token goes to memory only.
  @override
  Future<Result<AppUser>> login(String email, String password) {
    _csrf.reset();
    return guard(() async {
      final response = await _remote.login(
        LoginRequestDto(email: email, password: password),
      );
      _csrf.setToken(response.csrfToken);
      return response.user.toEntity();
    });
  }

  @override
  Future<Result<AppUser>> currentUser() =>
      guard(() async => (await _remote.me()).toEntity());

  @override
  Future<Result<void>> logout() => guard(_remote.logout);

  @override
  Future<Result<void>> changePassword(
    String currentPassword,
    String newPassword,
  ) => guard(() async {
    await _remote.changePassword(
      ChangePasswordRequestDto(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    );
    // The server re-issues this session; a new token is fetched on the next
    // unsafe request (APP_FLOW section 5).
    _csrf.reset();
  });
}
