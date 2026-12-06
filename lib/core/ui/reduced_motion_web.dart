import 'dart:js_interop';

import 'package:web/web.dart' as web;

const String _query = '(prefers-reduced-motion: reduce)';

/// Whether the browser or the operating system asks for reduced motion.
/// The Flutter web engine reads the colour scheme and contrast settings but
/// not this one, so the app reads it itself.
bool prefersReducedMotion() => web.window.matchMedia(_query).matches;

/// Calls [onChange] each time the setting changes. Returns a function that
/// removes the listener.
void Function() listenForReducedMotion(void Function(bool reduced) onChange) {
  final list = web.window.matchMedia(_query);
  final listener = ((web.Event _) => onChange(list.matches)).toJS;
  list.addEventListener('change', listener);
  return () => list.removeEventListener('change', listener);
}
