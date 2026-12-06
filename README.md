# SecureLearn LMS: web client

The Flutter Web client of SecureLearn, a learning management system with
role-based access (Student, TA, Lecturer, Course Director, Students Admin,
System Admin). It talks to the ASP.NET Core backend in `../backend`.

## Requirements

- Flutter 3.41.x (Dart 3.11) with web support
- Chrome (dev run). Edge, Firefox and Safari for the browser checks
- The backend running with dev seeding on (API on `http://localhost:5080`)

## Run in development

Start the backend first, then:

```sh
flutter pub get
flutter run -d chrome --web-port 5173 \
  --dart-define=API_BASE_URL=http://localhost:5080
```

Port 5173 matters: the backend's dev CORS allows only that origin.
`API_BASE_URL` is a public address, not a secret. A release build must not set
it (the app refuses to start, see FD1).

## Code generation

Freezed, json_serializable and Riverpod generators (the `*.g.dart` and
`*.freezed.dart` files are not committed):

```sh
dart run build_runner build
```

## Tests and checks

```sh
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

`test/security_sweep_test.dart` scans `lib/` for banned patterns (browser
storage, `print`, HTML injection, hard-coded hosts, server-owned request
fields, and so on).

## Release build

Same origin as the backend, no CDN, no `API_BASE_URL`:

```sh
flutter build web --release --csp --no-web-resources-cdn
```

`web/flutter_bootstrap.js` sets the engine's `fontFallbackBaseUrl` to a
same-origin path, so the app never contacts a Google fonts host.
`--wasm` also builds (optional, not the default).

## CSP check (dev only)

`tool/serve_csp.dart` serves `build/web` on `http://localhost:5173` with the
backend's exact Content-Security-Policy (plus `connect-src http://localhost:5080`
for testing), `nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`
and `Cache-Control: no-store`. It binds to loopback only.

```sh
flutter build web --profile --csp --no-web-resources-cdn \
  --dart-define=API_BASE_URL=http://localhost:5080
dart run tool/serve_csp.dart
```

Open http://localhost:5173 and watch the browser console for CSP violations.
It is a profile build because the release build refuses to start when
`API_BASE_URL` is set.

## Integration test

Login, landing page, sign out, against the dev backend. Credentials are read
from `--dart-define` at run time and are never stored in the code. Without
them the test is skipped.

Use a demo account that has **already changed its temporary password**, or the
login ends on the forced password-change page and the test fails. Start
ChromeDriver first (`chromedriver --port=4444`), then:

```sh
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/login_flow_test.dart \
  -d web-server --web-port 5173 \
  --dart-define=API_BASE_URL=http://localhost:5080 \
  --dart-define=IT_EMAIL=<demo-email> \
  --dart-define=IT_PASSWORD=<demo-password>
```

The password appears on the command line and in your shell history. Use a
throw-away demo account only.

## Documents

- [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md): phases, decisions, open items
- [docs/APP_FLOW.md](docs/APP_FLOW.md): screens, flows, security controls map
- [docs/design-decisions.md](docs/design-decisions.md): FD1 to FD13 and why
- [FRONTEND_GUIDELINES.md](FRONTEND_GUIDELINES.md): rules and checklist

## Security notes

- The session is an HttpOnly cookie set by the server. The app never sees it.
- Every POST, PUT, PATCH and DELETE sends the `X-XSRF-TOKEN` header (CSRF).
  The token is kept in memory only.
- Nothing is stored in the browser: no `localStorage`, `sessionStorage`,
  IndexedDB or cookies written by the app. Reloading starts from `GET /api/me`.
- No CDN and no third-party request: CanvasKit and the fonts (Atkinson
  Hyperlegible) are bundled, there are no inline scripts, and the CSP blocks
  everything else.
- Everything in the build is public. There are no secrets, keys or test
  credentials in the code or in `--dart-define`.
- The client hides what a role cannot do, but the server is the real
  enforcement. Client checks are for usability only.
