import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:frontend/core/auth/app_restart.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/csrf_interceptor.dart';
import 'package:frontend/core/network/session_events.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';

import '../core/network/support.dart';

/// A user for tests. IDs are plain strings.
AppUser makeUser({
  String id = 'u1',
  String email = 'user@example.com',
  String fullName = 'Test User',
  Set<Role> global = const {Role.student},
  List<OfferingRole> offering = const [],
  bool mustChange = false,
  String? departmentId,
  String? departmentName,
}) => AppUser(
  id: id,
  email: email,
  fullName: fullName,
  globalRoles: global,
  offeringRoles: offering,
  mustChangePassword: mustChange,
  departmentId: departmentId,
  departmentName: departmentName,
);

/// The JSON of `GET /api/me` for [user].
String meJson(AppUser user) => jsonEncode({
  'id': user.id,
  'email': user.email,
  'fullName': user.fullName,
  'roles': [
    for (final r in user.globalRoles)
      {'role': r.apiName, 'scopeType': 'global', 'scopeId': null},
    for (final r in user.offeringRoles)
      {'role': r.role.apiName, 'scopeType': 'course', 'scopeId': r.offeringId},
  ],
  'mustChangePassword': user.mustChangePassword,
  'departmentId': user.departmentId,
  'departmentName': user.departmentName,
});

String loginJson(AppUser user, String token) =>
    '{"user":${meJson(user)},"csrfToken":"$token"}';

/// A CSRF store that writes `reset` and `setToken:<t>` into [log].
class RecordingCsrf extends CsrfInterceptor {
  RecordingCsrf({
    required super.bare,
    required super.sessionEvents,
    required this.log,
  });

  final List<String> log;

  @override
  void reset() {
    log.add('reset');
    super.reset();
  }

  @override
  void setToken(String token) {
    log.add('setToken:$token');
    super.setToken(token);
  }
}

/// The real provider stack over a fake network: dio, CSRF, repositories, the
/// session controller. With `start: false` the container is built but the
/// session is not read (the app tests build their own scope). [log] has every request ("GET /api/me") and every CSRF
/// call ("reset", "setToken:x"), in order.
class Harness {
  Harness({
    FutureOr<Reply> Function(Recorded request)? handler,
    SessionState? initial,
    List<Override> overrides = const [],
    bool start = true,
  }) {
    adapter = ScriptedAdapter((request) {
      log.add('${request.method} ${request.path}');
      if (request.method == 'GET' && request.path == '/api/auth/csrf') {
        return const Reply(200, '{"token":"fetched-token"}');
      }
      return (handler ?? (_) => const Reply(500))(request);
    });
    container = ProviderContainer(
      retry: (count, error) => null,
      overrides: [
        sessionEventsProvider.overrideWith(
          (ref) => ref.read(sessionControllerProvider.notifier),
        ),
        appRestartControllerProvider.overrideWithValue(restart),
        initialSessionProvider.overrideWithValue(initial),
        ...overrideNetwork(),
        ...overrides,
      ],
    );
    // The app reads the session first thing: build it now.
    if (start) container.read(sessionControllerProvider);
  }

  final List<String> log = [];
  final AppRestartController restart = AppRestartController();
  late final ScriptedAdapter adapter;
  late final ProviderContainer container;

  /// The overrides that put [adapter] under dio and the CSRF store.
  List<Override> overrideNetwork() => [
    csrfInterceptorProvider.overrideWith(
      (ref) => RecordingCsrf(
        bare: buildBareDio(baseUrl: '', adapter: adapter),
        sessionEvents: () => ref.read(sessionEventsProvider),
        log: log,
      ),
    ),
    dioProvider.overrideWith(
      (ref) => buildDio(
        baseUrl: '',
        adapter: adapter,
        sessionEvents: () => ref.read(sessionEventsProvider),
        csrf: ref.watch(csrfInterceptorProvider),
      ),
    ),
  ];

  SessionController get session =>
      container.read(sessionControllerProvider.notifier);

  SessionState get state => container.read(sessionControllerProvider);

  Iterable<Recorded> requests(String method, String path) =>
      adapter.where(method, path);

  void dispose() => container.dispose();
}

/// Lets pending futures and zero timers run.
Future<void> settle([int rounds = 30]) async {
  for (var i = 0; i < rounds; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
