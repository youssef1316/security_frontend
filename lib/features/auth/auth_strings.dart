/// Fixed texts of the auth feature. None of them comes from the server.
abstract final class AuthStrings {
  static const String signInTitle = 'Sign in';
  static const String invalidCredentials = 'Invalid email or password.';
  static const String sessionEndedNotice =
      'Your session has ended. Please sign in again.';
  static const String otherAccountNotice =
      'You were signed out because another account signed in on this browser.';
  static const String idleNotice =
      'You were signed out after 30 minutes without activity.';

  static const String idleWarning =
      'You will be signed out soon because of inactivity.';
  static const String staySignedIn = 'Stay signed in';
  static const String signOut = 'Sign out';

  static const String changePasswordTitle = 'Change password';
  static const String forcedPasswordText =
      'Your password is temporary. Choose a new one to continue.';
  static const String normalPasswordText =
      'Choose a new password. Your other sessions will be signed out.';
  static const String passwordChanged =
      'Password changed. Your other sessions were signed out.';
  static const String passwordChangedNoRefresh =
      'Your password was changed. Sign out and sign in again to continue.';
  static const String sameAsCurrent =
      'The new password must be different from the current one.';
  static const String confirmMismatch = 'The passwords do not match.';
}
