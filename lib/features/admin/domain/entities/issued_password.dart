import 'package:flutter/foundation.dart';

import 'admin_user.dart';

/// A temporary password the server shows once (create account, reset).
///
/// It is only ever the return value of an action. It is never put in a
/// provider's state, a field of a long-lived object, a log or a URL, and
/// [toString] hides it, so printing or comparing states cannot leak it.
@immutable
class IssuedPassword {
  const IssuedPassword({required this.value, required this.expiresAt});

  final String value;
  final DateTime expiresAt;

  @override
  String toString() => 'IssuedPassword(<hidden>)';
}

/// The answer of "create account": the new user and their first temporary
/// password.
@immutable
class CreatedAccount {
  const CreatedAccount({required this.user, required this.password});

  final AdminUser user;
  final IssuedPassword password;

  @override
  String toString() => 'CreatedAccount(<hidden>)';
}
