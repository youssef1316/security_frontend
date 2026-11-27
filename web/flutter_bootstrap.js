{{flutter_js}}
{{flutter_build_config}}

// FD9: the CanvasKit engine downloads fallback glyph fonts from a Google
// fonts host by default (config key fontFallbackBaseUrl). The backend CSP
// blocks that host
// (connect-src 'self') and it would be a third-party request. Point the base
// URL at a same-origin path instead: a glyph that the bundled Roboto lacks
// then produces a harmless same-origin 404 (shown as a box), and the engine
// never contacts another host.
// This is an external file, so `script-src 'self'` still holds.
_flutter.loader.load({
  config: {
    fontFallbackBaseUrl: '/font-fallback-disabled/',
  },
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}},
  },
});
