import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/auth_strings.dart';
import '../config/app_config.dart';
import 'session_controller.dart';
import 'session_state.dart';

/// Client-side idle timer (APP_FLOW section 4.7). UX only: the server keeps
/// its own 30 minute timeout and is the real enforcement.
///
/// - Active only while signed in. It sees pointer and key events.
/// - After [warning] without input it opens a dialog. "Stay signed in" only
///   restarts the CLIENT timers: no request, no ping.
/// - After [timeout] it signs the user out with a notice.
/// - While the dialog is open, input does not reset anything: the user has to
///   choose.
class IdleTimer extends ConsumerStatefulWidget {
  const IdleTimer({
    super.key,
    required this.child,
    this.warning = AppConfig.idleWarning,
    this.timeout = AppConfig.idleTimeout,
    this.navigatorKey,
  });

  final Widget child;
  final Duration warning;
  final Duration timeout;

  /// The navigator that shows the dialog. This widget usually sits above the
  /// router's navigator, so the app passes the router's key. Without one the
  /// dialog uses this widget's own context.
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  ConsumerState<IdleTimer> createState() => _IdleTimerState();
}

class _IdleTimerState extends ConsumerState<IdleTimer> {
  Timer? _warningTimer;
  Timer? _timeoutTimer;
  bool _active = false;
  bool _warningShown = false;
  NavigatorState? _dialogNavigator;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    ref.listenManual<bool>(
      sessionControllerProvider.select((s) => s is SessionSignedIn),
      (previous, signedIn) => _setActive(signedIn),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _cancelTimers();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    _activity();
    return false; // never consume the key
  }

  void _setActive(bool active) {
    if (active == _active) return;
    _active = active;
    if (active) {
      _startTimers();
    } else {
      _cancelTimers();
      _warningShown = false;
    }
  }

  void _activity() {
    if (!_active || _warningShown) return;
    _startTimers();
  }

  void _startTimers() {
    _cancelTimers();
    _warningTimer = Timer(widget.warning, _showWarning);
    _timeoutTimer = Timer(widget.timeout, _expire);
  }

  void _cancelTimers() {
    _warningTimer?.cancel();
    _timeoutTimer?.cancel();
    _warningTimer = null;
    _timeoutTimer = null;
  }

  Future<void> _showWarning() async {
    if (!_active || _warningShown || !mounted) return;
    final dialogContext = widget.navigatorKey?.currentContext ?? context;
    if (!dialogContext.mounted) return;
    _warningShown = true;
    _dialogNavigator = Navigator.of(dialogContext);
    final stay = await showDialog<bool>(
      context: dialogContext,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Inactive'),
        content: const Text(AuthStrings.idleWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AuthStrings.signOut),
          ),
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AuthStrings.staySignedIn),
          ),
        ],
      ),
    );
    _dialogNavigator = null;
    if (!mounted || !_warningShown) return;
    _warningShown = false;
    if (stay ?? false) {
      // Client timers only. No request.
      if (_active) _startTimers();
    } else if (stay == false) {
      _cancelTimers();
      unawaited(ref.read(sessionControllerProvider.notifier).logout());
    }
  }

  void _expire() {
    if (!_active) return;
    _cancelTimers();
    _warningShown = false;
    final navigator = _dialogNavigator;
    _dialogNavigator = null;
    if (navigator != null && navigator.mounted && navigator.canPop()) {
      navigator.pop();
    }
    unawaited(
      ref
          .read(sessionControllerProvider.notifier)
          .logout(notice: AuthStrings.idleNotice),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _activity(),
      onPointerMove: (_) => _activity(),
      onPointerSignal: (_) => _activity(),
      child: widget.child,
    );
  }
}
