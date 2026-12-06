import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'core/auth/app_restart.dart';
import 'core/auth/idle_timer.dart';
import 'core/auth/session_controller.dart';
import 'core/auth/session_state.dart';
import 'core/network/session_events.dart';
import 'core/routing/app_router.dart';
import 'core/ui/app_theme.dart';
import 'core/ui/reduced_motion_scope.dart';
import 'core/ui/pages/server_unavailable_page.dart';
import 'core/ui/pages/splash_page.dart';

/// Never retry a failed provider (FD10).
Duration? neverRetry(int retryCount, Object error) => null;

/// The root. Listens to [AppRestartController] and builds a new
/// `ProviderScope` for every generation. A new key throws away every provider,
/// every cached list, the CSRF token (a new interceptor) and the router, so
/// no data of a previous user stays in memory (guidelines section 7).
class AppRoot extends StatelessWidget {
  const AppRoot({
    super.key,
    required this.restart,
    this.retry = neverRetry,
    this.overrides = const [],
  });

  final AppRestartController restart;
  final Duration? Function(int retryCount, Object error)? retry;

  /// Extra overrides, for tests.
  final List<Override> overrides;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: restart,
      builder: (context, _) => ProviderScope(
        key: ValueKey<int>(restart.generation),
        retry: retry,
        overrides: [
          // The network layer reads the session through this interface,
          // lazily, so there is no provider cycle.
          sessionEventsProvider.overrideWith(
            (ref) => ref.read(sessionControllerProvider.notifier),
          ),
          appRestartControllerProvider.overrideWithValue(restart),
          initialSessionProvider.overrideWithValue(restart.initialState),
          ...overrides,
        ],
        child: const App(),
      ),
    );
  }
}

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'SecureLearn LMS',
      debugShowCheckedModeBanner: false,
      // Light mode only (FD14).
      theme: buildTheme(Brightness.light),
      themeMode: ThemeMode.light,
      routerConfig: router,
      builder: (context, child) => ReducedMotionScope(
        child: Consumer(
          builder: (context, ref, _) {
            final session = ref.watch(sessionControllerProvider);
            return switch (session) {
              SessionUnknown() => const SplashPage(),
              SessionUnavailable() => ServerUnavailablePage(
                onRetry: () =>
                    ref.read(sessionControllerProvider.notifier).refresh(),
              ),
              _ => IdleTimer(
                navigatorKey: router.routerDelegate.navigatorKey,
                child: child ?? const SizedBox.shrink(),
              ),
            };
          },
        ),
      ),
    );
  }
}
