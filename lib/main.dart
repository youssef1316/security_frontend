import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';
import 'core/auth/app_restart.dart';
import 'core/config/app_config.dart';
import 'core/ui/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // FD1: refuse to start with a bad or release-time API base URL.
  final startupError = configError(
    isRelease: kReleaseMode,
    apiBaseUrl: AppConfig.apiBaseUrl,
  );
  if (startupError != null) {
    throw StateError(startupError);
  }
  _installErrorHandlers();
  // Guidelines section 18: build the semantics tree from the start so screen
  // readers and automated tests can see it on the web.
  SemanticsBinding.instance.ensureSemantics();
  usePathUrlStrategy();
  runApp(
    AppRoot(
      restart: appRestart,
      // No silent retries: a failed provider shows its error right away (FD10).
      retry: (retryCount, error) => null,
    ),
  );
}

/// Guidelines section 14: errors are printed only while debugging and are
/// never sent anywhere (no third-party service, no server).
void _installErrorHandlers() {
  FlutterError.onError = (details) {
    if (kDebugMode) {
      debugPrint(details.exceptionAsString());
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) {
      debugPrint(error.toString());
    }
    return true;
  };
  if (kReleaseMode) {
    // A broken widget shows a plain box, never details.
    ErrorWidget.builder = (details) => const _ErrorBox();
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox();

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Something went wrong',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: appFontFamily,
              fontSize: 16,
              color: Color(0xFF000000),
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
