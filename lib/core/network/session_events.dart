import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'session_events.g.dart';

/// What the network layer tells the session. The real implementation is the
/// session controller (F4). It is an interface so that dio does not depend on
/// the session: dio -> session -> repository -> dio would be a provider cycle.
abstract interface class SessionEvents {
  /// A `401` (not on login), or the signed-in user changed (FD13).
  void onUnauthenticated();

  /// A `403` with `code: password.change_required` (FD2).
  void onPasswordChangeRequired();

  /// Before a CSRF retry: is the browser session still the same user as this
  /// tab (FD13)? False means drop the request.
  Future<bool> confirmSameUser();
}

/// Does nothing and always confirms. Used until F4 overrides the provider.
class NoopSessionEvents implements SessionEvents {
  const NoopSessionEvents();

  @override
  void onUnauthenticated() {}

  @override
  void onPasswordChangeRequired() {}

  @override
  Future<bool> confirmSameUser() async => true;
}

/// F4 overrides this with the session controller.
@Riverpod(keepAlive: true)
SessionEvents sessionEvents(Ref ref) => const NoopSessionEvents();
