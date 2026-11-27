import 'dart:async';

import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/network/paged.dart';
import 'package:frontend/features/account/domain/entities/user_session.dart';
import 'package:frontend/features/account/domain/repositories/account_repository.dart';
import 'package:frontend/features/announcements/domain/entities/announcement.dart';
import 'package:frontend/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:frontend/features/auth/domain/repositories/auth_repository.dart';

/// A session controller for widget tests: no network, no restart. It records
/// what the UI asks for.
class FakeSessionController extends SessionController {
  FakeSessionController(this.initial, {this.onRefresh});

  final SessionState initial;

  /// What a `refresh()` changes the state to, if anything.
  final SessionState Function()? onRefresh;

  final List<String?> logouts = [];
  int refreshes = 0;

  @override
  SessionState build() => initial;

  @override
  Future<void> logout({String? notice}) async {
    logouts.add(notice);
  }

  @override
  Future<void> refresh() async {
    refreshes++;
    final next = onRefresh?.call();
    if (next != null) state = next;
  }
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.onLogin, this.onChangePassword});

  Future<Result<AppUser>> Function(String email, String password)? onLogin;
  Future<Result<void>> Function(String current, String next)? onChangePassword;
  final List<String> logins = [];
  int logouts = 0;

  @override
  Future<Result<AppUser>> login(String email, String password) {
    logins.add(email);
    return onLogin!(email, password);
  }

  @override
  Future<Result<AppUser>> currentUser() => throw UnimplementedError('not used');

  @override
  Future<Result<void>> logout() async {
    logouts++;
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> changePassword(String current, String next) =>
      onChangePassword!(current, next);
}

class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository(this.sessions);

  List<UserSession> sessions;
  final List<String> revoked = [];
  Result<void> revokeResult = const Ok<void>(null);

  @override
  Future<Result<List<UserSession>>> listMySessions() async =>
      Ok(List.of(sessions));

  @override
  Future<Result<void>> revokeSession(String id) async {
    revoked.add(id);
    if (revokeResult is Ok<void>) {
      sessions = [
        for (final s in sessions)
          if (s.id != id) s,
      ];
    }
    return revokeResult;
  }
}

class FakeAnnouncementRepository implements AnnouncementRepository {
  FakeAnnouncementRepository(this.items);

  final List<Announcement> items;

  @override
  Future<Result<Paged<Announcement>>> listGlobal({
    int? page,
    int? pageSize,
  }) async => Ok(
    Paged<Announcement>(
      items: items,
      page: 1,
      pageSize: pageSize ?? 20,
      totalCount: items.length,
      totalPages: 1,
    ),
  );
}
