# SecureLearn LMS Frontend: Development Plan (Flutter Web)

> **Status (2026-11-22): F0 to F11 built.** 1004 tests green, `flutter analyze` clean, release build with `--csp --no-web-resources-cdn` OK. Backend D98 added for B1 (968 backend tests). Still manual: the browser matrix, one integration-test run against the backend, and the same-origin CSP test after backend item 18.

## Context
`frontend/` is the default `flutter create` template: one `lib/main.dart`, the default `web/index.html`, and `cupertino_icons` as the only dependency (Flutter 3.41.2 stable, Dart ^3.11). The backend is **finished for the local phase** (S0 to S12, 958 tests). Its real contract is `backend/docs/endpoints.md` (57 routes) and `backend/docs/design-decisions.md` (D1 to D97). The goal is a feature-first, Clean Architecture, MVVM Flutter Web client that follows `FRONTEND_GUIDELINES.md` and its security rules, works in any modern browser at any screen size, and has a detailed app-flow document.

**Decisions made with you**
| Topic | Decision |
|---|---|
| State + DI | **Riverpod 3 + code generation** (`riverpod_annotation` / `riverpod_generator`), as in guidelines §7. `Notifier`/`AsyncNotifier` = ViewModels. |
| Dev setup | `flutter run -d chrome --web-port 5173` → API `http://localhost:5080` through the backend's dev-only CORS. Release = same origin, empty base URL. |
| Docs | `frontend/DEVELOPMENT_PLAN.md` (this plan), `frontend/docs/APP_FLOW.md` (detailed flow), `frontend/docs/design-decisions.md` (FD log). |
| Git | Not a repo. I run no git commands. You commit yourself. |
| Agents | None used. Any later agent needs your permission first (model + effort). |

---

## Where the backend differs from FRONTEND_GUIDELINES (logged as FD1 to FD10)
The backend is the contract. Where it changed, the frontend follows it:

| # | Guideline says | Backend reality | Frontend handling |
|---|---|---|---|
| FD1 | Same origin, no CORS, `baseUrl: ''` | Dev: API on :5080, dev CORS for :5173 | `AppConfig.apiBaseUrl` from `--dart-define=API_BASE_URL` (dev only, not a secret). `withCredentials = true` only when it is set. `main()` refuses to start if `kReleaseMode && apiBaseUrl.isNotEmpty`. |
| FD2 | `/activate?token=` page | No activation (D61). Temporary password + **must-change gate** (D62): every route except `/me`, `/me/password`, logout answers `403 password.change_required` | No `/activate` route. `user.mustChangePassword` → guard forces `/change-password`. Any `403 password.change_required` → `SessionController.refresh()`. |
| FD3 | Login: reset → fetch CSRF → POST | CSRF token is bound to the identity. A token fetched while signed in fails on login (D32). The login response returns a new `csrfToken`. | Login: if a session exists, log out first → `reset()` → fetch the token while signed out → POST → set the token from `LoginResponse.csrfToken` (no extra fetch). |
| FD4 | Match CSRF failure on ProblemDetails `type` `/csrf` | Bare `400` with **no body** (`AntiforgeryValidationFilter`) | Treat "400 with no ProblemDetails body on POST/PUT/PATCH/DELETE" as a CSRF failure → fetch a new token and retry once. **Open item:** ask the backend for `code: "csrf.invalid"`. |
| FD5 | Failures without codes | ProblemDetails has `code` (e.g. `grade.version_conflict`, `enrolment.self_grading`, `upload.signature_mismatch`), plus `413` and `428` | `Forbidden/NotFound/Conflict/ValidationFailure` carry `String? code`. 413 → file-too-large field error. 428 → "Reload and try again". Code-specific messages live in `failure_messages.dart`. |
| FD6 | Grade `version` | `etag` (quoted xmin) in the staff submission list and the `ETag` header | `Grade.etag` is sent as `If-Match` on the CD PATCH. 409 → reload the list. |
| FD7 | Role list | `roles: [{role, scopeType: global\|course, scopeId}]`, `mustChangePassword` | `AppUser.globalRoles` + `offeringRoles`. Unknown roles or scopes are ignored, never guessed. |
| FD8 | Paging unspecified | `{items, page, pageSize, totalCount, totalPages}`, pageSize 1..100 | One `Paged<T>` entity + one `PagedTable` widget. |
| FD9 | Fonts bundled | CanvasKit fetches fallback glyphs from `fonts.gstatic.com`, which the CSP blocks | Bundle **Roboto** (Apache 2.0, copied from the Flutter SDK cache) only; the app has no Arabic text (user decision). Arabic, CJK and emoji may show as boxes, which is accepted. |
| FD13 | (not covered) | The cookie is per browser, shared by all tabs | One browser, one session: each tab checks `GET /api/me` on `visibilitychange` and before any CSRF retry. A `401` or a different user id signs the tab out to `/login` and drops the pending request (user decision). |
| FD10 | (Riverpod 2 era) | Riverpod 3 retries failed providers automatically | `ProviderScope(retry: (_, __) => null)`: no silent retries of 401/403/404. |

---

## "Works in any browser, any size" strategy
- **Supported:** the latest 2 versions of Chrome, Edge, Firefox and Safari (macOS + iOS), plus Chrome Android. `<noscript>` text for anything else.
- **Renderer:** the default build (CanvasKit, works in all of the above). In F11, test `--wasm` (skwasm, which falls back to CanvasKit by itself where WasmGC is missing; the CSP already allows `'wasm-unsafe-eval'`) and keep the faster one that passes.
- **Breakpoints (Material 3 window classes)** in `core/ui/breakpoints.dart`: compact <600, medium 600–839, expanded 840–1199, large ≥1200.
  - Navigation: `Drawer` below 840, `NavigationRail` from 840, extended rail from 1200. Content is centred, max 1200 wide.
  - Tables: `DataTable` from 600 (horizontal scroll when it is wider), a card list below 600, from the same column definitions.
  - Forms: max 560 wide, one column. Dialogs are scrollable `AlertDialog`s at every size (a full-screen confirm dialog was judged wrong in F3).
- No fixed heights. Works at 200% text scale and browser zoom. Light and dark follow the system.
- Browser behaviour: `usePathUrlStrategy()`, deep-link refresh, back/forward through go_router, a page title per route (`Title`), Enter submits, Esc closes dialogs, a logical focus order, and `SelectableText` for hashes and the one-time password.
- Works in private mode: nothing depends on `localStorage`.
- Only shared widgets in `core/ui/widgets` read the screen size. Pages never use `MediaQuery` directly.

---

## Target structure (guidelines §3, with these additions)
```
lib/
  main.dart  app.dart
  core/
    config/app_config.dart              apiBaseUrl (FD1), maxUploadBytes 25 MB, allowedExtensions, idle minutes
    network/ api_client.dart csrf_interceptor.dart error_interceptor.dart guard.dart api_paths.dart problem_details.dart paged.dart
    error/   failure.dart result.dart failure_messages.dart
    auth/    session_controller.dart session_state.dart role.dart idle_timer.dart
    routing/ app_router.dart routes.dart role_guard.dart safe_redirect.dart
    validation/validators.dart
    ui/      app_theme.dart breakpoints.dart widgets/(AppScaffold, AsyncValueView, PagedTable, ConfirmDialog, ErrorText, OneTimeSecretDialog, DateRangeField, FilePickField)
    utils/   date_format.dart file_download.dart
  features/<feature>/{data/{datasources,models,repositories}, domain/{entities,repositories,usecases}, presentation/{viewmodels,pages,widgets}}, <feature>_providers.dart, <feature>_strings.dart
    auth  account  announcements  courses(offering content)  assignments  submissions  grades
    director  students_admin  admin  security  guidance
assets/fonts/  Roboto-{Regular,Italic,Medium,Bold}.ttf  Roboto_LICENSE.txt
web/  index.html (no inline script) flutter_bootstrap.js manifest.json
test/  mirrors lib/      integration_test/
tool/serve_csp.dart     dev-only static server with the CSP header (F11, dart:io only, no packages)
```

**Routes** (guidelines §9 plus the FD2 changes): `/login`, `/change-password`, `/account`, `/security-guidance`, `/403`, `/`, `/student/{courses,submissions,grades}`, `/staff/offerings`, `/offerings/:offeringId/{materials,assignments,announcements}`, `/offerings/:offeringId/assignments/:assignmentId[/submissions]`, `/announcements` (global, read; newest 3 also shown on every landing page), `/director/{offerings,courses/new}`, `/director/offerings/:offeringId/staff`, `/director/courses/:courseId/offerings/new`, `/students-admin/offerings[/:id/enrolments]`, `/admin/{users,users/:id,announcements}`, `/admin/security/{incidents,login-attempts,audit-logs}`, `/admin/reports/access`. Every prefix gets a guard entry and a routing test.

---

## Phases (build in order; each one ends with a check)
Each phase: write the code + tests, update `docs/APP_FLOW.md` and `docs/design-decisions.md`, then run `dart run build_runner build -d`, `flutter analyze` and `flutter test`. I give you the exact commands with a one-line note on anything new.

### F0. Docs first
- `DEVELOPMENT_PLAN.md`: this plan.
- `docs/APP_FLOW.md`, the detailed app flow, with Mermaid diagrams:
  1. Boot: `index.html` → `flutter_bootstrap.js` → `main()` (error handlers, semantics, URL strategy, FD1 guard) → `ProviderScope` → `SessionController` (`Unknown` → `GET /api/me`) → router.
  2. Layer flow of one request: View → ViewModel → UseCase → Repository → RemoteDataSource → Dio → `CsrfInterceptor` → `ErrorInterceptor` → `guard()` → `Result`/`Failure` → message. Traced with "Lecturer publishes a grade".
  3. Auth flows: login (FD3), forced password change (FD2), normal password change, logout (clear + new `ProviderScope` key), 401 expiry, idle warning at 25 min and sign-out at 30, multi-tab behaviour, sessions list and revoke.
  4. The guard as a decision diagram: unknown / signed out / must change / role prefix / safe `?from=`.
  5. Per-role journeys (Student, TA, Lecturer, CD, Students Admin, System Admin): screen → action → API route → possible answers (from `endpoints.md`).
  6. The grade lifecycle as the UI sees it: none → draft (PUT) → published (Lecturer) → CD edit (PATCH + If-Match, 409/428).
  7. Upload (client checks → fields first, file last → progress → receipt) and download (anchor + `Content-Disposition`).
  8. Error table: status/code → Failure → message → UI action.
  9. Responsive rules and the browser matrix.
  10. Security controls map: each guideline rule → the file that implements it.
- `docs/design-decisions.md`: FD1 to FD10 (above).
- Check: you read them and agree.

### F1. Project setup
- Use `flutter pub add` (latest compatible, pinned `^`): `flutter_riverpod riverpod_annotation go_router dio freezed_annotation json_annotation file_picker web path intl`; dev: `build_runner riverpod_generator freezed json_serializable mocktail http_mock_adapter`. Remove `cupertino_icons`. Commit `pubspec.lock`; generated files are git-ignored (guidelines §5.1).
- `analysis_options.yaml` as in guidelines §21. Fonts deferred to F3 (Roboto, copied from the Flutter SDK cache).
- `web/index.html`: real title and description, `<noscript>`, only the `flutter_bootstrap.js` tag, no CSP meta. `manifest.json` name.
- Folder skeleton, plus `main.dart` and `app.dart` with an empty router.
- Check: `flutter analyze` clean. `flutter build web --release --csp --no-web-resources-cdn` succeeds.

### F2. Core: errors, network, validation
- `Failure` (with `code`, FD5), `Result`, `failure_messages.dart` (guidelines §14 + codes), `ProblemDetails` parser, `mapDioException` (400/401/403/404/409/413/428/429/5xx, network), `guard()`.
- `AppConfig`, `ApiPaths` (all ~57 paths, ids through `Uri.encodeComponent`, relative unless FD1), `buildDio` (one instance, timeouts, `BrowserHttpClientAdapter`), `CsrfInterceptor` (plain `Interceptor` + a separate bare Dio for the token fetch and the retry, to avoid the `QueuedInterceptor` deadlock; one shared in-flight fetch; memory only; FD3/FD4 retry once), `ErrorInterceptor` (401 → `onExpired`, except login; 403 `password.change_required` → refresh). `CsrfInterceptor` takes a `confirmSameUser` callback that runs before the retry; when it returns false the request is dropped (FD13, wired to the session in F4).
- `Validators` (guidelines §13 + `maxMark` > 0 ≤ 999.99, date windows ≤ 90 days), `date_format.dart` (UTC in, local out), `file_download.dart`.
- Tests: every status → Failure; CSRF header only on unsafe methods; retry once and never loop; reset; ApiPaths encodes `../` and `/`; all validators.

### F3. UI shell and theme
- `app_theme.dart` (seed `#1F4E79`, M3, light/dark, Roboto), `breakpoints.dart`, `AppScaffold` (role-aware nav items, role switcher, user menu), `AsyncValueView`, `PagedTable`, `ConfirmDialog`, `ErrorText`, `OneTimeSecretDialog`.
- `main.dart`: `FlutterError.onError`, `PlatformDispatcher.onError`, release `ErrorWidget.builder`, `debugPrint` only under `kDebugMode`, `ensureSemantics()`, `usePathUrlStrategy()`, `ProviderScope(retry: null)` (FD10).
- Tests: the scaffold at 360 / 800 / 1280 widths and at 2.0 text scale with no overflow; the table switches to cards below 600.

### F4. Auth, session, routing, account
- auth feature: `Login`, `Logout`, `GetCurrentUser`, `ChangePassword`; account feature: `ListMySessions`, `RevokeSession`.
- `SessionController` (keepAlive), `SessionState` (Unknown / SignedOut / SignedIn(user)), `roleRedirect` (must-change first, then role prefixes), `safe_redirect.dart` (only a known route, starts with `/`, not `//`), splash, `/403`, 404.
- Pages: Login (generic error, 429 wait message, password-manager autofill), Change password (forced and normal; field errors from the server), Account (sessions table, revoke, "this device"), Security guidance (static, no external links), global announcements on the home page (read).
- FD13: the session controller remembers the user id, re-checks `GET /api/me` on `visibilitychange` and serves as `confirmSameUser`; a mismatch signs the tab out.
- Idle timer (pointer and keyboard listener, warning dialog, no server pings). Logout rebuilds the root `ProviderScope` key.
- Tests: the routing table (6 roles × every prefix → allowed / `/403` / `/login`), open redirect rejected (`//evil.com`, `https://…`, unknown path), must-change forces `/change-password` on every route, login VM states and double-submit guard, session expiry clears state.

### F5. Student
- My courses (active + completed, a "read-only" chip for completed), offering tabs (materials + download, announcements, assignments), assignment detail (submit: `file_picker` `withData`, extension and 25 MB check, progress, late warning, SHA-256 receipt; hidden when read-only), my submissions + download, my grades (published only: mark/max, feedback, released date).
- Tests: VM states, the submit button is disabled while uploading and when read-only, there is no grade UI on submissions.

### F6. Staff (TA + Lecturer)
- Teaching offerings, materials (upload with `title` + `visibleFrom` fields **before** the file; soft-delete), assignments (create/edit, due date picker, max mark), announcements (create/delete), the submissions table (download, draft grade editor via PUT, `grade.published_locked` message).
- Lecturer only: Publish per row + "Publish all drafts" with a confirm dialog that states the count.
- Widget tests: **a TA has no Publish button, a Lecturer does**.

### F7. Course Director
- Directed offerings (paged), create course (department/programme picker from `GET /api/departments`, code/credits validation), create offering (year `YYYY/YY`, term, dates), offering staff (list, assign via the `staff-directory` lookup with an optional end date, end assignment, `staff.self_grading` message).
- Submissions + download + grade edit (PATCH, `If-Match` = `etag`; 409 → "changed by someone else" + reload; draft → `grade.not_published` message).
- **B1 resolved (backend D98, user decision):** the CD lists assignments with `GET /api/director/offerings/{offeringId}/assignments` (`id, offeringId, title, dueAt, maxMark`, no instructions) and opens the submissions list from there.
- Widget tests: no Publish, no materials or upload links.

### F8. Students Admin
- Offerings list (code, title, year, term only), enrolments (status filter, add via the student lookup, status change offering only the moves D11 allows, specific 409 messages). There are no links to content.
- Widget test: no content, submission or grade links anywhere.

### F9. System Admin: users and announcements
- Users (search + paging, create with an optional role marker and department → `OneTimeSecretDialog` shows the temporary password **once**, then it is cleared from memory), user detail (edit, activate/deactivate, assign/revoke CD/SA/SysAdmin only, reset temporary password, force logout, the 409 codes for the last-admin and self-reset rules), global announcements (create/delete).
- Tests: the secret is not kept in any provider state after the dialog closes; no grade values anywhere.

### F10. System Admin: security reports
- Incidents, login attempts, audit logs (date range ≤ 90 days, filters, paging; values shown as plain text), access report (per-user sections) + CSV download through the anchor.
- Tests: window validation, filter → query parameters, no grade fields.

### F11. Hardening and cross-browser
- `tool/serve_csp.dart`: serves `build/web` (profile build with `API_BASE_URL`) with the exact backend CSP plus `connect-src http://localhost:5080` (a test-only addition) and an SPA fallback. Check the console for CSP violations in every browser. The exact same-origin CSP test waits for the backend to serve the build (backend open item 18).
- Manual matrix (Chrome, Edge, Firefox, Safari, iOS Safari / simulator, Chrome Android or a device): login, deep-link refresh, back button, upload, download, keyboard only, 200% zoom, dark mode, private window.
- Sweep: no `print`, no `localStorage`, no `innerHTML`/`HtmlElementView`, no CDN URLs, no secrets, and no server-owned fields in request DTOs (grep checklist from guidelines §22).
- `integration_test`: login → landing → logout against the dev backend. Credentials come from `--dart-define` at run time, are never written in code, and use the demo accounts (D96).
- Check: `flutter analyze`, `flutter test`, `dart format --set-exit-if-changed .`, and the release build all green.

---

## Verification (end to end)
1. `dart run build_runner build -d && flutter analyze && flutter test`: all green.
2. Backend: `dotnet run --project src/SecureLearn.Web --launch-profile http` (seeding on, demo data D96).
3. `flutter run -d chrome --web-port 5173 --dart-define=API_BASE_URL=http://localhost:5080`. Log in as each demo account → forced password change → the role's landing page → do the role's main action → logout.
4. In DevTools: the session cookie is HttpOnly (not readable from JS), `X-XSRF-TOKEN` is on unsafe requests only, nothing is in localStorage or sessionStorage, and no request goes to a third-party host.
5. F11 CSP server + browser matrix: no CSP violations, layout works from 360 px to 1920 px.
6. `flutter build web --release --csp --no-web-resources-cdn` with no `API_BASE_URL` → builds. With it set → the app refuses to start (FD1 guard).

## Open items (need you or the backend)
- **B1 (resolved, D98):** Course Director assignment list (see F7). The CD also cannot learn an assignment's `maxMark`: `GradeDto` has no `maxMark`, it only comes from the assignment list.
- **B2:** No "my courses" list for the CD. A course is only reachable through its offerings (`OfferingDto.courseId`), so a new course with no offering cannot be found again. UI workaround: after "create course", go straight to "create offering" for it.
- **FD4:** backend ProblemDetails `code: "csrf.invalid"` for CSRF failures (small backend change, out of this scope).
- Serving the Flutter build from Kestrel (backend item 18) is needed for the final same-origin CSP test.
