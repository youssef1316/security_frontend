import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../admin_providers.dart';
import '../../domain/accounts_scope.dart';
import '../../domain/entities/admin_user.dart';

part 'user_detail_view_model.g.dart';

/// The user of the detail page. There is no "get one user" route, so the user
/// is found again in the list (a bounded search: 10 pages of 100). After a
/// change the search starts with the user's email, which is one short request.
/// A missing user ends as a `NotFoundFailure`.
@riverpod
class UserDetailViewModel extends _$UserDetailViewModel {
  int _request = 0;

  @override
  Future<AdminUser> build(
    String userId, {
    AccountsScope scope = AccountsScope.admin,
  }) => _load(null);

  Future<AdminUser> _load(String? emailHint) async {
    final result = await ref.read(findAdminUserProvider(scope: scope))(
      userId,
      emailHint: emailHint,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  /// Loads the user again. The old data stays visible while it loads.
  Future<void> reload() async {
    final request = ++_request;
    final hint = state.value?.email;
    final next = await AsyncValue.guard(() => _load(hint));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
