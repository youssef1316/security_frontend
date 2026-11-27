import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'session_state.dart';

part 'app_restart.g.dart';

/// Lives OUTSIDE the `ProviderScope` (guidelines section 7). A restart bumps
/// [generation]; `AppRoot` then builds a new `ProviderScope` with a new key,
/// so every provider, cached list, CSRF token and the router are recreated and
/// no data of the previous user stays in memory.
class AppRestartController extends ChangeNotifier {
  int _generation = 0;
  SessionState? _initialState;

  int get generation => _generation;

  /// The state the new scope starts with, or null to load `GET /api/me`.
  SessionState? get initialState => _initialState;

  void restart(SessionState initialState) {
    _generation++;
    _initialState = initialState;
    notifyListeners();
  }
}

/// The one app-wide instance.
final AppRestartController appRestart = AppRestartController();

/// Tests override this with their own controller.
@Riverpod(keepAlive: true)
AppRestartController appRestartController(Ref ref) => appRestart;
