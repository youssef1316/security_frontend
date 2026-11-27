/// Fixed texts of the guidance page. Static: no links to other sites.
abstract final class GuidanceStrings {
  static const String title = 'Security guidance';
  static const String intro =
      'A few habits keep your account and your coursework safe.';

  static const List<(String, String)> sections = [
    (
      'Spot phishing',
      'Be careful with messages that rush you, ask for your password, or send '
          'you to a page you did not expect. SecureLearn staff never ask for '
          'your password. Check the sender and the address before you sign '
          'in, and type the address yourself when in doubt.',
    ),
    (
      'Use a password manager',
      'A password manager creates long random passwords and fills them in '
          'only on the right site. This sign-in page works with password '
          'managers.',
    ),
    (
      'Never reuse passwords',
      'Use a different password for every site. If one site leaks a password, '
          'the others stay safe.',
    ),
    (
      'Never share your temporary password',
      'A System Admin gives you a temporary password once. It is only for '
          'you. Change it at your first sign-in and do not share it, not even '
          'with staff.',
    ),
    (
      'Sign out on shared computers',
      'Always use Sign out when you finish on a computer that others use, and '
          'close the browser window.',
    ),
    (
      'Report incidents',
      'If you think someone else used your account, or you see something '
          'strange, tell the System Admin at once.',
    ),
  ];
}
