import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/app_restart.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/session_events.dart';
import 'package:frontend/features/auth/auth_strings.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';

import '../../core/network/support.dart';
import '../../support/harness.dart';

const _expired = SessionSignedOut(
  notice: AuthStrings.sessionEndedNotice,
  keepFrom: true,
);
const _otherAccount = SessionSignedOut(notice: AuthStrings.otherAccountNotice);

void main() {
  final alice = makeUser(id: 'a', fullName: 'Alice');
  final bob = makeUser(id: 'b', fullName: 'Bob');

  Reply me(AppUser user) => Reply(200, meJson(user));

  group('refresh', () {
    test('200 signs in', () async {
      final h = Harness(handler: (_) => me(alice));
      addTearDown(h.dispose);
      expect(h.state, const SessionUnknown());
      await settle();
      expect(h.state, SessionSignedIn(alice));
      expect(h.requests('GET', '/api/me'), hasLength(1));
      expect(h.restart.generation, 0);
    });

    test('401 signs out with no notice and no restart', () async {
      final h = Harness(handler: (_) => const Reply(401));
      addTearDown(h.dispose);
      await settle();
      expect(h.state, const SessionSignedOut());
      expect(h.restart.generation, 0);
    });

    test('a network error is Unavailable, not signed out', () async {
      final h = Harness(handler: (_) => throw StateError('offline'));
      addTearDown(h.dispose);
      await settle();
      expect(h.state, const SessionUnavailable());
    });

    test('a 5xx is Unavailable', () async {
      final h = Harness(handler: (_) => const Reply(503));
      addTearDown(h.dispose);
      await settle();
      expect(h.state, const SessionUnavailable());
    });

    test('Retry from Unavailable goes through Unknown and recovers', () async {
      var online = false;
      final h = Harness(handler: (_) => online ? me(alice) : const Reply(503));
      addTearDown(h.dispose);
      await settle();
      expect(h.state, const SessionUnavailable());
      online = true;
      final future = h.session.refresh();
      expect(h.state, const SessionUnknown());
      await future;
      expect(h.state, SessionSignedIn(alice));
    });

    test('a failure keeps a signed-in user', () async {
      var fail = false;
      final h = Harness(
        initial: SessionSignedIn(alice),
        handler: (_) => fail ? const Reply(500) : me(alice),
      );
      addTearDown(h.dispose);
      fail = true;
      await h.session.refresh();
      expect(h.state, SessionSignedIn(alice));
    });

    test(
      'the 403 password.change_required answer refreshes the session',
      () async {
        var mustChange = false;
        final h = Harness(
          initial: SessionSignedIn(alice),
          handler: (r) {
            if (r.path == '/api/me') {
              return me(makeUser(id: 'a', mustChange: mustChange));
            }
            return const Reply(
              403,
              '{"status":403,"code":"password.change_required"}',
            );
          },
        );
        addTearDown(h.dispose);
        mustChange = true;
        await h.container
            .read(dioProvider)
            .get<Object?>('/api/other')
            .then((_) {}, onError: (Object _) {});
        await settle();
        final state = h.state;
        expect(state, isA<SessionSignedIn>());
        expect((state as SessionSignedIn).user.mustChangePassword, isTrue);
      },
    );
  });

  group('initialSessionProvider', () {
    test('a given state skips the network', () async {
      final h = Harness(initial: const SessionSignedOut(notice: 'hello'));
      addTearDown(h.dispose);
      expect(h.state, const SessionSignedOut(notice: 'hello'));
      await settle();
      expect(h.adapter.requests, isEmpty);
      expect(h.state, const SessionSignedOut(notice: 'hello'));
    });
  });

  group('onUnauthenticated', () {
    test('resets csrf and restarts with the notice and keepFrom', () async {
      final h = Harness(initial: SessionSignedIn(alice));
      addTearDown(h.dispose);
      h.session.onUnauthenticated();
      expect(h.log, ['reset']);
      expect(h.restart.generation, 1);
      expect(h.restart.initialState, _expired);
    });

    test('a 401 from any call does the same', () async {
      final h = Harness(
        initial: SessionSignedIn(alice),
        handler: (_) => const Reply(401),
      );
      addTearDown(h.dispose);
      await h.container
          .read(dioProvider)
          .get<Object?>('/api/student/grades')
          .then((_) {}, onError: (Object _) {});
      expect(h.restart.generation, 1);
      expect(h.restart.initialState, _expired);
    });

    test('a wrong password (401 on login) is not an expiry', () async {
      final h = Harness(
        initial: const SessionSignedOut(),
        handler: (_) => const Reply(401),
      );
      addTearDown(h.dispose);
      await h.container
          .read(dioProvider)
          .post<Object?>('/api/auth/login', data: {'email': 'x'})
          .then((_) {}, onError: (Object _) {});
      expect(h.restart.generation, 0);
    });

    test('when nobody is signed in it only resets csrf', () async {
      final h = Harness(initial: const SessionSignedOut());
      addTearDown(h.dispose);
      h.session.onUnauthenticated();
      expect(h.log, ['reset']);
      expect(h.restart.generation, 0);
    });

    test('is not repeated once the app restarted', () async {
      final h = Harness(initial: SessionSignedIn(alice));
      addTearDown(h.dispose);
      h.session.onUnauthenticated();
      h.session.onUnauthenticated();
      expect(h.restart.generation, 1);
    });
  });

  group('confirmSameUser (FD13)', () {
    test('SignedIn(a) and 200(a): true', () async {
      final h = Harness(
        initial: SessionSignedIn(alice),
        handler: (_) => me(alice),
      );
      addTearDown(h.dispose);
      expect(await h.session.confirmSameUser(), isTrue);
      expect(h.restart.generation, 0);
      expect(h.state, SessionSignedIn(alice));
    });

    test('SignedIn(a) and 200(b): false and restart with the other-account '
        'notice', () async {
      final h = Harness(
        initial: SessionSignedIn(alice),
        handler: (_) => me(bob),
      );
      addTearDown(h.dispose);
      expect(await h.session.confirmSameUser(), isFalse);
      expect(h.restart.generation, 1);
      expect(h.restart.initialState, _otherAccount);
    });

    test(
      'SignedIn(a) and 401: false, one restart, session-ended notice',
      () async {
        final h = Harness(
          initial: SessionSignedIn(alice),
          handler: (_) => const Reply(401),
        );
        addTearDown(h.dispose);
        expect(await h.session.confirmSameUser(), isFalse);
        expect(h.restart.generation, 1);
        expect(h.restart.initialState, _expired);
      },
    );

    test(
      'SignedOut and 200(b): the state becomes SignedIn(b), false',
      () async {
        final h = Harness(
          initial: const SessionSignedOut(),
          handler: (_) => me(bob),
        );
        addTearDown(h.dispose);
        expect(await h.session.confirmSameUser(), isFalse);
        expect(h.state, SessionSignedIn(bob));
        expect(h.restart.generation, 0);
      },
    );

    test('SignedOut and 401: true', () async {
      final h = Harness(
        initial: const SessionSignedOut(),
        handler: (_) => const Reply(401),
      );
      addTearDown(h.dispose);
      expect(await h.session.confirmSameUser(), isTrue);
      expect(h.state, const SessionSignedOut());
      expect(h.restart.generation, 0);
    });

    test('a network error: false, the session is kept', () async {
      final h = Harness(
        initial: SessionSignedIn(alice),
        handler: (_) => throw StateError('offline'),
      );
      addTearDown(h.dispose);
      expect(await h.session.confirmSameUser(), isFalse);
      expect(h.state, SessionSignedIn(alice));
      expect(h.restart.generation, 0);
      // The interceptor does not report a dropped request (FD13), so nothing
      // else can sign the user out here.
    });

    test('a user adopted from another tab stays signed in, and a later real '
        '401 still signs out', () async {
      final h = Harness(
        initial: const SessionSignedOut(),
        handler: (_) => me(bob),
      );
      addTearDown(h.dispose);
      expect(await h.session.confirmSameUser(), isFalse);
      expect(h.state, SessionSignedIn(bob));
      expect(h.restart.generation, 0);
      h.session.onUnauthenticated(); // a real 401 later on
      expect(h.restart.generation, 1);
    });

    test('the CSRF interceptor drops the retry and signs the tab out when '
        'another user is signed in', () async {
      final h = Harness(
        initial: SessionSignedIn(alice),
        handler: (r) {
          if (r.path == '/api/me') return me(bob);
          return const Reply(400); // a bare 400: a CSRF failure (FD4)
        },
      );
      addTearDown(h.dispose);
      await h.container
          .read(dioProvider)
          .post<Object?>('/api/other', data: {'a': 1})
          .then((_) {}, onError: (Object _) {});
      // The request was not retried as the other user.
      expect(h.requests('POST', '/api/other'), hasLength(1));
      expect(h.restart.generation, 1);
      expect(h.restart.initialState, _otherAccount);
    });
  });

  group('tab visibility (FD13)', () {
    test('one visibility change makes at most one call', () async {
      final h = Harness(
        initial: SessionSignedIn(alice),
        handler: (_) => me(alice),
      );
      addTearDown(h.dispose);
      h.session.tabBecameVisible();
      h.session.tabBecameVisible();
      h.session.tabBecameVisible();
      await Future<void>.delayed(
        SessionController.visibilityDebounce +
            const Duration(milliseconds: 100),
      );
      await settle();
      expect(h.requests('GET', '/api/me'), hasLength(1));
    });

    test('a different user signs this tab out', () async {
      final h = Harness(
        initial: SessionSignedIn(alice),
        handler: (_) => me(bob),
      );
      addTearDown(h.dispose);
      await h.session.checkStillSameUser();
      expect(h.restart.initialState, _otherAccount);
    });

    test('nothing is checked while the session is loading', () async {
      final h = Harness(handler: (_) => me(alice));
      addTearDown(h.dispose);
      h.state; // build
      await h.session.checkStillSameUser();
      expect(h.requests('GET', '/api/me'), hasLength(0));
      await settle();
    });
  });

  group('logout', () {
    test('clears and restarts when the POST works', () async {
      final h = Harness(
        initial: SessionSignedIn(alice),
        handler: (_) => const Reply(204),
      );
      addTearDown(h.dispose);
      await h.session.logout();
      expect(h.requests('POST', '/api/auth/logout'), hasLength(1));
      expect(h.log.last, 'reset');
      expect(h.restart.generation, 1);
      expect(h.restart.initialState, const SessionSignedOut());
    });

    for (final (name, handler) in <(String, Reply Function(Recorded))>[
      ('500', (_) => const Reply(500)),
      ('401', (_) => const Reply(401)),
      ('network error', (_) => throw StateError('offline')),
    ]) {
      test('clears and restarts even when the POST fails ($name)', () async {
        final h = Harness(initial: SessionSignedIn(alice), handler: handler);
        addTearDown(h.dispose);
        await h.session.logout();
        expect(h.requests('POST', '/api/auth/logout'), hasLength(1));
        expect(h.log.last, 'reset');
        expect(h.restart.generation, 1);
        // No notice and no ?from=, also not after a 401 on logout.
        expect(h.restart.initialState, const SessionSignedOut());
      });
    }

    test('can carry a notice (idle timeout)', () async {
      final h = Harness(
        initial: SessionSignedIn(alice),
        handler: (_) => const Reply(204),
      );
      addTearDown(h.dispose);
      await h.session.logout(notice: AuthStrings.idleNotice);
      expect(
        h.restart.initialState,
        const SessionSignedOut(notice: AuthStrings.idleNotice),
      );
    });

    test('a second logout call does nothing', () async {
      final h = Harness(
        initial: SessionSignedIn(alice),
        handler: (_) => const Reply(204),
      );
      addTearDown(h.dispose);
      await Future.wait([h.session.logout(), h.session.logout()]);
      expect(h.requests('POST', '/api/auth/logout'), hasLength(1));
      expect(h.restart.generation, 1);
    });
  });

  group('provider wiring', () {
    test('sessionEventsProvider resolves to the SessionController without a '
        'cycle', () async {
      final h = Harness(initial: SessionSignedIn(alice));
      addTearDown(h.dispose);
      final events = h.container.read(sessionEventsProvider);
      expect(events, isA<SessionController>());
      expect(events, same(h.session));
      // Dio, the CSRF store and the repositories all build fine too.
      expect(h.container.read(dioProvider), isNotNull);
    });

    test('the default (no override) is still the no-op', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(sessionEventsProvider), isA<NoopSessionEvents>());
    });

    test('the real providers (no repository overrides) build and talk through '
        'the controller', () async {
      final h = Harness(handler: (_) => me(alice));
      addTearDown(h.dispose);
      await settle();
      expect(h.state, SessionSignedIn(alice));
    });
  });

  test('AppRestartController counts generations and keeps the state', () {
    final c = AppRestartController();
    var notified = 0;
    c.addListener(() => notified++);
    c.restart(const SessionSignedOut());
    c.restart(const SessionSignedOut(notice: 'x'));
    expect(c.generation, 2);
    expect(c.initialState, const SessionSignedOut(notice: 'x'));
    expect(notified, 2);
  });

  test('the user is built from the roles', () async {
    final user = makeUser(
      global: {Role.lecturer},
      offering: const [OfferingRole('o1', Role.ta)],
    );
    expect(user.allRoles, {Role.lecturer, Role.ta});
    expect(user.allRoleNames, {'Lecturer', 'TA'});
    expect(user.rolesIn('o1'), {Role.ta});
    expect(user.rolesIn('o2'), isEmpty);
    expect(user.has(Role.lecturer), isTrue);
    expect(user.has(Role.ta), isFalse);
  });
}
