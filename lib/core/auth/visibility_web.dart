import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Calls [onVisible] each time the tab becomes visible again (FD13). Returns a
/// function that removes the listener.
void Function() registerVisibilityListener(void Function() onVisible) {
  final listener = ((web.Event _) {
    if (web.document.visibilityState == 'visible') onVisible();
  }).toJS;
  web.document.addEventListener('visibilitychange', listener);
  return () => web.document.removeEventListener('visibilitychange', listener);
}
