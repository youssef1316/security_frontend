# SecureLearn LMS Frontend: App Flow

## 0. How to read this file

This file explains how the Flutter Web client works, step by step. It is written for the developer and for a university marker.

- Every API route, status code and error code comes from `backend/docs/endpoints.md`. If this file and that file ever disagree, `endpoints.md` is right.
- Every decision called `FD1` to `FD12` is explained in `docs/design-decisions.md`.
- `B1` is resolved by backend D98 (a CD-only assignment list). `B2` is still open (see section 8 and `design-decisions.md`).
- Words in `code font` are names of files, classes, routes or headers.
- Short word list:
  - **ViewModel**: the class that holds the state of one screen (a Riverpod `Notifier`).
  - **Use case**: a small class that does one thing, for example `PublishGrade`.
  - **Repository**: the class that hides where data comes from.
  - **CSRF token**: a secret value that proves a write request comes from our own page, not from another website.
  - **ProblemDetails**: the JSON error format the server sends (`status`, `title`, `correlationId`, and sometimes `code` or `errors`).
  - **Guard**: the router rule that decides if a user may open a page.

**Status: Built (F0 to F11, 2026-11-22). 1004 tests green. Differences found while building were folded into this file; the security controls map in section 13 still names the planned files, and the F11 `test/security_sweep_test.dart` guards the grep rules.**

Nothing in this file is built yet. Names of files and tests follow the target structure in `DEVELOPMENT_PLAN.md`. Test files mirror `lib/` (for example `lib/core/network/csrf_interceptor.dart` is tested by `test/core/network/csrf_interceptor_test.dart`). The exact test file names may change when the code is written.

---

## 1. Big picture

### 1.1 Browser and server

```mermaid
flowchart LR
    subgraph Browser
        FW["Flutter Web app<br/>(memory only: user, CSRF token)"]
        CJ["Cookie store<br/>__Host-lms_session (HttpOnly)<br/>__Host-lms_af (antiforgery)"]
    end
    subgraph Kestrel["Kestrel (ASP.NET Core)"]
        API["/api routes"]
        STATIC["Static files<br/>(Flutter build, release only)"]
    end
    FW -- "fetch or XHR to /api<br/>X-XSRF-TOKEN on POST PUT PATCH DELETE" --> API
    CJ -. "sent automatically by the browser" .-> API
    API -- "Set-Cookie: session and antiforgery" --> CJ
    STATIC -- "index.html, flutter_bootstrap.js, CanvasKit, fonts" --> FW
```

Plain words:

- The **session cookie** `__Host-lms_session` is `HttpOnly`. JavaScript and Dart cannot read it. The browser adds it to every request by itself. The app never sees the session token.
- The **antiforgery cookie** `__Host-lms_af` goes with the CSRF token. The token itself comes in the body of `GET /api/auth/csrf` (`{ "token" }`) and in the body of the login response (`csrfToken`). The app keeps the token in memory only and sends it in the `X-XSRF-TOKEN` header on `POST`, `PUT`, `PATCH` and `DELETE`.
- **Release build:** the Flutter files and the API come from the same origin. API paths are relative (`/api/...`). There is no CORS.
- **Development (FD1, FD12):** Flutter runs on `http://localhost:5173` and the API on `http://localhost:5080`. The app uses `API_BASE_URL` and `withCredentials = true`. The backend has dev-only CORS for this.

### 1.2 Flutter layers

```mermaid
flowchart LR
    V["View<br/>(Page widget)"] -->|"watches state, sends intents"| VM["ViewModel<br/>(Notifier / AsyncNotifier)"]
    VM -->|"calls"| UC["UseCase"]
    UC -->|"calls"| RI["Repository interface<br/>(domain)"]
    RIMPL["RepositoryImpl<br/>(data)"] -. "implements" .-> RI
    RIMPL --> RDS["RemoteDataSource"]
    RDS --> API["ApiClient (dio)<br/>CsrfInterceptor, ErrorInterceptor"]
    API --> NET[("Server /api")]
```

The `RepositoryImpl` wraps every call in `guard()`. `guard()` turns a `DioException` into a `Failure` in one place. Every repository method returns `Result<T>`: `Ok(value)` or `Err(failure)`.

### 1.3 Layer import rules

| Layer | Contains | May import | Must NOT import |
|---|---|---|---|
| `domain` | Entities, repository interfaces, use cases, failures | `core/` (`Result`, `Failure`), pure Dart | Flutter, dio, freezed JSON, `data/`, `presentation/` |
| `data` | DTOs (freezed + json), remote data sources, repository implementations, mappers | `domain`, `core/network` | `presentation` |
| `presentation` | ViewModels, state classes, pages, widgets | `domain`, `core/ui` | `data` (only providers in `<feature>_providers.dart` wire it) |

More rules:

- Views hold no business logic and make no API call. They show state and send user intents to the ViewModel.
- ViewModels never touch dio or DTOs, and never hold a `BuildContext`. They call use cases and turn a `Failure` into a message.
- Entities mirror the **response** DTOs. The client never sees storage keys, hashes or similar fields.
- Request DTOs hold only fields the client may set. They never carry `gradedBy`, `enrolledBy`, `assignedBy`, `status` or other server-owned fields.
- All wiring (dependency injection) is done with Riverpod providers in `<feature>_providers.dart` (FD11).

---

## 2. Boot sequence

```mermaid
sequenceDiagram
    autonumber
    participant B as Browser
    participant IH as index.html
    participant FB as flutter_bootstrap.js
    participant M as main()
    participant SC as SessionController
    participant API as Server /api
    participant R as go_router

    B->>IH: GET / (or a deep link, the server falls back to index.html)
    IH->>FB: load the single script tag (no inline script)
    FB->>B: load main.dart.js and CanvasKit from the same origin
    FB->>M: start the Flutter engine, call main()
    M->>M: WidgetsFlutterBinding.ensureInitialized()
    M->>M: FD1 guard: if kReleaseMode and API_BASE_URL is not empty, stop (throw)
    M->>M: FlutterError.onError and PlatformDispatcher.onError (debugPrint only in debug)
    M->>M: ErrorWidget.builder = plain "Something went wrong" box in release
    M->>M: SemanticsBinding.ensureSemantics()
    M->>M: usePathUrlStrategy()
    M->>M: runApp(ProviderScope(key, retry: null, child: App))
    M->>SC: first read, state = SessionUnknown, schedules refresh()
    M->>R: build router (redirect reads the session state)
    R->>B: show SplashPage (the URL is kept)
    SC->>API: GET /api/me
    alt 200 MeDto
        API-->>SC: id, email, fullName, roles, mustChangePassword
        SC->>SC: state = SignedIn(user)
    else 401
        API-->>SC: 401
        SC->>SC: state = SignedOut
    end
    SC-->>R: state changed, refreshListenable fires
    R->>R: roleRedirect (section 6)
    R->>B: landing page, requested deep link, /change-password or /login
```

Notes:

- `index.html` has a real title and description, a `<noscript>` text for browsers without JavaScript, and only the `flutter_bootstrap.js` tag. There is no inline script and no CSP `<meta>` (the server header is the only CSP).
- The FD1 guard is the first thing `main()` checks. A release build that was made with `API_BASE_URL` set must not start, because it would send requests to another origin.
- `ProviderScope(retry: null)` switches off Riverpod 3 automatic retries (FD10). A failed provider is never silently retried, so a 401, 403 or 404 is not repeated.
- **Splash state:** while the session is `SessionUnknown`, the router keeps the URL and the root widget shows `SplashPage` (a plain progress indicator with a text label). This keeps a deep link, such as `/student/grades` after a browser refresh, until `GET /api/me` answers. Then the guard runs once with the real state.
- A first `GET /api/me` that fails because of the network or a `5xx` gives `SessionUnavailable`, not `SignedOut`: the app shows "Cannot reach the server" with a Retry button (`ServerUnavailablePage`). Only a `401` means signed out. If a user is already signed in, a failed refresh keeps the signed-in state.

---

## 3. One request through all layers: "Lecturer publishes all grades of an assignment"

Route: `POST /api/offerings/{offeringId}/assignments/{assignmentId}/grades/publish`. Only a Lecturer of that offering may call it (policy `Lecturer` and scope `PublishGrade`). There is no body. This is the only way to publish: the single-grade publish route was removed. The server refuses (`409 grade.ungraded_submissions`) while any submission has no grade, and on success it posts a course-wide announcement.

```mermaid
sequenceDiagram
    autonumber
    participant V as View (SubmissionsPage)
    participant VM as GradePublishViewModel
    participant UC as PublishAllGrades
    participant RP as GradeRepository
    participant RI as GradeRepositoryImpl
    participant DS as GradeRemoteDataSource
    participant D as dio
    participant CI as CsrfInterceptor
    participant S as Server
    participant EI as ErrorInterceptor

    V->>VM: user taps "Publish all drafts", publishAll()
    VM->>VM: if state.busy then return (double-submit guard)
    VM->>VM: state = busy
    VM->>UC: call(offeringId, assignmentId)
    UC->>RP: publishAll(offeringId, assignmentId)
    RP->>RI: publishAll(...)
    RI->>RI: guard(() async => ...)
    RI->>DS: publishAll(offeringId, assignmentId)
    DS->>D: post(ApiPaths.publishAllGrades(...))
    D->>CI: onRequest (POST is an unsafe method)
    CI->>CI: use the token in memory, or fetch it once with GET /api/auth/csrf
    CI->>D: add header X-XSRF-TOKEN
    D->>S: POST (the browser adds the session cookie)
    alt 200 BulkPublishResult
        S-->>D: 200 { assignmentId, publishedCount, submissionIds }
        D-->>DS: Response
        DS-->>RI: BulkPublishResultDto
        RI-->>RP: Ok(BulkPublishResult)
        RP-->>UC: Ok(BulkPublishResult)
        UC-->>VM: Ok(BulkPublishResult)
        VM->>VM: state = message "Published N grades.", busy = false
        VM-->>V: new state
        V->>V: the table reloads, rows show the chip "Published"
        V->>V: SemanticsService.sendAnnouncement("Published N grades.")
    else error response
        S-->>D: 4xx or 5xx
        D->>CI: onError
        CI->>EI: pass on, unless it is a CSRF failure (see below)
        EI->>EI: 401 (not login) calls SessionEvents.onUnauthenticated, 403 password.change_required calls onPasswordChangeRequired
        EI-->>RI: DioException
        RI->>RI: mapDioException(e) gives a Failure
        RI-->>VM: Err(Failure)
        VM->>VM: state = errorMessage from failure_messages.dart
        VM-->>V: show ErrorText and announce it
    end
```

### 3.1 What the View sees on each path

| Server answer | Failure | What the Lecturer sees | UI action |
|---|---|---|---|
| `200` | none (`Ok`) | "Published N grades." The rows change to "Published". Screen readers read the message. | The table and the offering announcements reload (the server posted a course-wide announcement). |
| `403` | `ForbiddenFailure` | "You do not have permission to do this." | None. (A TA or Course Director never sees the button. A `403` here means the roles changed.) |
| `403` with `code: "password.change_required"` | `ForbiddenFailure(code)` | Nothing in the form. | `ErrorInterceptor` calls `SessionController.refresh()`. The guard sends the user to `/change-password`. |
| `404` (assignment not of this offering) | `NotFoundFailure` | "This item was not found or you do not have access to it." | Reload the submissions list. |
| `409` with `code: "grade.ungraded_submissions"` | `ConflictFailure(code)` | "Some submissions have no grade yet. Grade every submission, then publish all." | Reload the list. The button is normally already disabled, with the reason written next to it. |
| `400` with no body | CSRF failure (FD4) | Nothing at first. | The interceptor fetches a new token and sends the same request once more (below). |

### 3.2 The CSRF retry (FD4)

```mermaid
sequenceDiagram
    autonumber
    participant D as dio
    participant CI as CsrfInterceptor
    participant S as Server
    D->>S: POST with X-XSRF-TOKEN (old or wrong token)
    S-->>D: 400 with NO body (AntiforgeryValidationFilter)
    D->>CI: onError
    CI->>CI: unsafe method, 400, no ProblemDetails body, extra csrfRetried is not set
    CI->>S: GET /api/auth/csrf
    S-->>CI: 200 { token }
    CI->>CI: store the new token (memory only), set extra csrfRetried = true
    CI->>S: the same request again with the new token
    alt retry works
        S-->>D: 2xx
    else retry fails again
        S-->>D: error
        D->>D: no second retry, the error goes on to mapDioException
    end
```

Why "no body": a validation error is also a `400`, but it has a ProblemDetails body. The antiforgery filter sends a bare `400`. So "400, no body, unsafe method" means CSRF. The backend change `code: "csrf.invalid"` is requested (see open items), and then this rule can use the code.

---

## 4. Session and auth flows

### 4.1 Session states

```mermaid
stateDiagram-v2
    [*] --> Unknown : app starts
    Unknown --> SignedOut : GET /api/me answers 401 or fails
    Unknown --> MustChange : GET /api/me answers 200, mustChangePassword true
    Unknown --> Active : GET /api/me answers 200, mustChangePassword false

    SignedOut --> MustChange : login 200, mustChangePassword true
    SignedOut --> Active : login 200, mustChangePassword false

    MustChange --> Active : POST /api/me/password 204, then GET /api/me
    MustChange --> SignedOut : logout, expiry (401) or idle timeout
    Active --> MustChange : any API 403 password.change_required, then refresh()
    Active --> SignedOut : logout, expiry (401) or idle timeout

    state "SignedIn (mustChange = true)" as MustChange
    state "SignedIn (mustChange = false)" as Active
```

| State | Meaning | Router behaviour |
|---|---|---|
| `SessionUnknown` | `GET /api/me` has not answered yet. | Stay on the URL, show the splash. |
| `SessionSignedOut` | No valid session. | Only public routes. Everything else goes to `/login?from=...`. |
| `SessionSignedIn(user)` with `mustChangePassword = true` | Temporary password still in use. | Every route goes to `/change-password`, except `/change-password` and `/security-guidance`. |
| `SessionSignedIn(user)` with `mustChangePassword = false` | Normal use. | Role checks (section 6). |

The user is the `AppUser` built from `MeDto(id, email, fullName, roles, mustChangePassword)`. `roles` is a list of `{role, scopeType, scopeId}`. `scopeType` is `global` or `course`. For a `course` role, `scopeId` is the offering id. The client puts `global` roles in `AppUser.globalRoles` and `course` roles in `AppUser.offeringRoles` (FD7). A role name or scope type the client does not know is ignored, never guessed.

### 4.2 Login (FD3)

```mermaid
sequenceDiagram
    autonumber
    participant V as LoginPage
    participant VM as LoginViewModel
    participant UC as Login use case
    participant CI as CsrfInterceptor
    participant S as Server
    participant SC as SessionController
    participant R as Router

    V->>VM: submit(email, password)
    VM->>VM: if state.submitting then return (double-submit guard)
    VM->>UC: call(email, password)
    opt a session exists on the client
        UC->>S: POST /api/auth/logout (failure ignored)
        UC->>SC: clear user
    end
    UC->>CI: reset() (forget the old token)
    UC->>S: GET /api/auth/csrf (signed out)
    S-->>CI: 200 { token } + __Host-lms_af cookie
    UC->>S: POST /api/auth/login { email, password } + X-XSRF-TOKEN
    alt 200
        S-->>UC: { user: MeDto, csrfToken } + __Host-lms_session cookie
        UC->>CI: setToken(csrfToken) (memory only, no extra fetch)
        UC->>SC: SignedIn(user)
        SC-->>R: state changed
        alt user.mustChangePassword
            R->>V: go to /change-password
        else a safe from= value
            R->>V: go to from
        else
            R->>V: go to the landing page
        end
    else 401
        S-->>UC: 401 Invalid email or password.
        UC-->>VM: Err(UnauthenticatedFailure)
        VM-->>V: "Invalid email or password."
    else 429
        S-->>UC: 429 + Retry-After
        UC-->>VM: Err(RateLimitedFailure)
        VM-->>V: "Too many attempts. Please wait a minute and try again."
    end
```

Why this order (D32 and FD3):

- The CSRF token is **bound to the identity**. A token fetched while signed in is refused on login (`400`). So the app logs out first (if needed), forgets the token, and fetches a new one while signed out.
- Login **always starts a new session**. The server ignores any session cookie sent with `POST /api/auth/login`. This stops session fixation (an attacker planting a session cookie).
- The login response already holds a fresh `csrfToken`, so the app stores it and does not call `GET /api/auth/csrf` again.

Login errors:

| Answer | What the user sees | Notes |
|---|---|---|
| `401` | "Invalid email or password." | Always the same text. Wrong password, unknown email, an expired temporary password (older than 72 h) and a locked account all give the same `401`. |
| `429` | "Too many attempts. Please wait a minute and try again." If `Retry-After` can be read, the page shows the seconds and disables the button until then. | Login limit: 5 per minute per IP. |
| Lockout | The same "Invalid email or password." | 5 wrong passwords lock the account for 15 minutes. The server gives the same `401`, so the page cannot tell. The page never says "locked". |
| `400` with ProblemDetails | Field messages under the fields. | For example an empty email. |
| Network | "Cannot reach the server. Check your connection and try again." | |

The password field uses `obscureText`, `autocorrect: false`, `enableSuggestions: false` and `autofillHints: [AutofillHints.password]`, so password managers work (the guidance page recommends them).

### 4.3 Forced password change (FD2)

A System Admin creates a user and gets a temporary password, shown once. It is valid for 72 hours. There is no activation page and no activation route. At first login, `mustChangePassword` is `true`.

```mermaid
sequenceDiagram
    autonumber
    participant U as User
    participant R as Router guard
    participant P as ChangePasswordPage
    participant SC as SessionController
    participant S as Server

    U->>R: opens any route
    R->>R: SignedIn with mustChangePassword true
    R->>P: redirect to /change-password
    U->>P: current (temporary) password, new password, confirm
    P->>P: Validators.newPassword (12+ chars, upper, lower, digit, symbol)
    P->>S: POST /api/me/password { currentPassword, newPassword }
    alt 204
        S-->>P: 204 (other sessions revoked, this session re-issued without the must-change flag)
        P->>SC: refresh()
        SC->>S: GET /api/me
        S-->>SC: 200 MeDto (mustChangePassword false)
        SC-->>R: state changed
        R->>U: landing page
    else 400
        S-->>P: field errors (wrong current password, weak new password, new equals the temporary one)
        P->>U: messages under the fields
    else 429
        S-->>P: 429 (limit 5 per 15 minutes per IP)
        P->>U: "Too many attempts. Please wait a minute and try again."
    end
```

Rules:

- While the flag is set, the server answers `403` with `code: "password.change_required"` on every route except `GET /api/me`, `POST /api/me/password` and `POST /api/auth/logout` (and the anonymous `GET /api/auth/csrf` and login).
- If any API call returns `403` with that code (for example the admin reset the password while the user had a page open), `ErrorInterceptor` calls `SessionController.refresh()`. `GET /api/me` then shows `mustChangePassword: true` and the guard moves the user to `/change-password`.
- Success is `204`. The server revokes all **other** sessions of this user and keeps the current one. The app does not need a new login.
- The CSRF token is reset after a successful change as a precaution. If the server still refuses the old token, the FD4 retry recovers once.
- The only things a user in this state can do are: change the password, read `/security-guidance`, or sign out.

### 4.4 Normal password change (`/account`)

1. The user opens `/account` and fills in current password, new password and confirmation.
2. The page checks the rules locally (usability only), then sends `POST /api/me/password`.
3. `204`: the server revokes all other sessions and keeps this one. The page shows "Password changed. Your other sessions were signed out." and refreshes the sessions list.
4. `400`: field errors (wrong current password, weak password, new equals current) are shown under the fields. `429`: the rate-limit message.

### 4.5 Logout

```mermaid
sequenceDiagram
    autonumber
    participant V as User menu
    participant SC as SessionController
    participant S as Server
    participant CI as CsrfInterceptor
    participant App as Root widget
    participant R as Router

    V->>SC: logout()
    SC->>S: POST /api/auth/logout (X-XSRF-TOKEN)
    alt 204
        S-->>SC: 204 (session revoked)
    else any failure, including 401 and network errors
        S-->>SC: error (ignored)
    end
    SC->>CI: reset() (forget the CSRF token)
    SC->>SC: state = SignedOut
    SC->>App: new ProviderScope key
    App->>App: every provider is disposed, no data of the old user stays in memory
    App->>R: new router starts at /login
```

The client always clears its own state, even when the request fails. Rebuilding the root `ProviderScope` with a new `Key` removes every old ViewModel and cached list in one step. A `401` on logout is not treated as an expiry (the user is signing out anyway).

### 4.6 Session expiry (401 from any call except login)

1. Any API call returns `401`.
2. `ErrorInterceptor` calls `SessionEvents.onUnauthenticated()` (implemented by `SessionController` in F4) (it does nothing for `POST /api/auth/login`, where `401` means a wrong password).
3. `onUnauthenticated()` resets the CSRF token and sets `SignedOut`. The guard sends the user to `/login?from=<current path>`.
4. The login page shows: "Your session has ended. Please sign in again."
5. After the next login, the user returns to `from` if it passes the safe rule (section 6.2) and the role guard.

### 4.7 Idle timeout

| Timer | Value | Who enforces it |
|---|---|---|
| Server sliding timeout | 30 minutes without an API call | Server (real enforcement) |
| Server absolute timeout | 8 hours after login | Server (real enforcement) |
| Client warning | 25 minutes without input | Client (`idle_timer.dart`, UX only) |
| Client sign-out | 30 minutes without input | Client (UX only) |

- `idle_timer.dart` listens for pointer and keyboard events while the user is signed in.
- At 25 minutes it opens a dialog: "You will be signed out soon because of inactivity." with "Stay signed in" and "Sign out". "Stay signed in" closes the dialog and restarts the client timer only (no request is sent).
- At 30 minutes it runs the logout flow (4.5).
- **No keep-alive pings.** The client never calls the server on a timer to keep the session alive. The server clock moves only with real API calls.
- Limit to know: the client counts keyboard and pointer input, the server counts API calls. A user who types in a form for 30 minutes without any API call can reach the server's timeout first. The next call gets `401` and flow 4.6 runs. The server stays the real enforcement.

### 4.8 Multiple tabs

- Each tab has its own memory. Each tab calls `GET /api/me` when it loads.
- The cookie store is shared by all tabs.
- Logout in tab A: tab B gets `401` on its next call, runs flow 4.6 and goes to `/login`.
- **One browser, one session (FD13).** If a different user signs in in tab B, tab A must not continue as that user. Tab A remembers the user id it loaded with and calls `GET /api/me` (1) when it becomes visible again (`visibilitychange`) and (2) before any CSRF retry (FD4). On `401` or a different id, tab A drops the pending request, clears its memory (new `ProviderScope` key) and goes to `/login` with "You were signed out because another account signed in on this browser." Signing back in as user A replaces B's cookie, so B's tabs are signed out the same way.

### 4.9 My sessions (`/account`)

| Step | API | Result |
|---|---|---|
| Open `/account` | `GET /api/me/sessions` | `200` list: id, IP, user agent, created, last seen, expires, `isCurrent`. |
| The current device is marked "This device" | none | Revoke stays enabled; its confirm dialog says it signs you out, and it runs the logout flow (4.5). |
| Revoke another session | `DELETE /api/me/sessions/{id}` (CSRF) | `204`: the row disappears. `404`: another user's or unknown id, shown as the NotFound message and the list reloads. |

IP address and user agent are shown as plain text with `Text`.

---

## 5. CSRF token lifecycle

| Event | What happens to the token |
|---|---|
| App starts | No token. |
| First unsafe request while signed in (no token yet) | `CsrfInterceptor` fetches one with `GET /api/auth/csrf` and keeps it in memory. |
| Login (FD3) | `reset()`, then `GET /api/auth/csrf` while signed out, then the login `POST`. The token from `LoginResponse.csrfToken` replaces it. |
| Every `POST`, `PUT`, `PATCH`, `DELETE` | Header `X-XSRF-TOKEN: <token>` is added. Never on `GET`. |
| Password change | `reset()` as a precaution. A new token is fetched on the next unsafe request. |
| Logout | `reset()`. |
| Session expiry (`onUnauthenticated`) | `reset()`. |
| `400` with no body on an unsafe method (FD4) | Fetch a new token, retry the same request **once**, never loop. |
| Storage | Memory only. Never `localStorage`, `sessionStorage`, IndexedDB, a cookie set by Dart, or the URL. |

The interceptor is a plain `Interceptor`. Requests that need a token at the same moment share one in-flight fetch, so only one token is fetched. The token fetch and the single retry go through a separate "bare" Dio with no interceptors, because a `QueuedInterceptor` that sends a nested request on the same Dio can deadlock (the guidelines' §11.1 sample has this flaw).

---

## 6. Routing and the guard

### 6.1 `roleRedirect` decision

```mermaid
flowchart TD
    A["roleRedirect(session, location)"] --> B{"Session state?"}
    B -- "Unknown" --> B1["return null<br/>(stay, the splash shows)"]
    B -- "SignedOut" --> C{"Public route?<br/>/login, /security-guidance"}
    C -- "yes" --> C1["return null"]
    C -- "no" --> C2["return /login?from=encoded location<br/>(from is dropped if it is just /)"]
    B -- "SignedIn" --> D{"user.mustChangePassword?"}
    D -- "yes" --> D1{"location is /change-password<br/>or /security-guidance?"}
    D1 -- "yes" --> D2["return null"]
    D1 -- "no" --> D3["return /change-password"]
    D -- "no" --> E{"location is /login<br/>or /change-password?"}
    E -- "yes" --> E1["return landingFor(user)"]
    E -- "no" --> F{"location is /?"}
    F -- "yes" --> F1["return landingFor(user)"]
    F -- "no" --> G{"Prefix in the guard table<br/>and the user has none of its roles?"}
    G -- "yes" --> G1["return /403"]
    G -- "no" --> G2["return null (allowed)"]
```

Notes:

- `landingFor(user)` uses this priority: SystemAdmin goes to `/admin/users`, StudentsAdmin to `/students-admin/offerings`, CourseDirector to `/director/offerings`, Lecturer or TA to `/staff/offerings`, Student to `/student/courses`, otherwise `/403`.
- Prefix matching works on whole path segments. `/student` matches `/student` and `/student/...`, and does **not** match `/students-admin/...`. (A plain `startsWith('/student')` would wrongly match `/students-admin`. A routing test covers this.)
- `/students-admin/students/accounts` and `/students-admin/students/accounts/:id` sit under the `students-admin` prefix, so the guard table above is unchanged: only a Students Admin opens them (a System Admin gets `/403`, and the System Admin's `/admin/users*` stay System Admin only).
- A signed-out user who opens an unknown path is sent to `/login`. A signed-in user gets the 404 page (`errorBuilder`).
- `/account` and `/announcements` need a signed-in user with no must-change flag. They have no role prefix.

### 6.2 The safe `?from=` rule

`safe_redirect.dart` accepts a `from` value only when **all** of these are true:

1. It starts with `/`.
2. It does not start with `//` (that would be a link to another host).
3. It matches a known route in `routes.dart` (path only, query and fragment are removed first).
4. It is not `/login`.

Otherwise the app ignores it and goes to the landing page. An absolute URL such as `https://evil.example` is never followed. After the `from` value passes, the normal guard still runs, so a user cannot reach a page their role is not allowed to open.

Examples: `/student/grades` is accepted. `//evil.com`, `https://evil.com`, `/not-a-route`, `/login` and an empty value are rejected.

### 6.3 Full route table

Common errors (`401` expiry, `403 password.change_required`, `429`, `5xx`, network) apply to every API call and are in section 11. The column "API routes used" lists only the calls the page makes. All paths start with `/api`.

| Route | Page | Who (guard) | API routes used |
|---|---|---|---|
| `/login` | Login | Public (signed-in users go to the landing page) | `GET /auth/csrf`, `POST /auth/login`, `POST /auth/logout` (only if a session exists) |
| `/change-password` | Forced password change | Any signed-in user (needed when `mustChangePassword`) | `POST /me/password`, `GET /me`, `POST /auth/logout` |
| `/account` | Account: change password, my sessions | Any signed-in user (after the change) | `POST /me/password`, `GET /me/sessions`, `DELETE /me/sessions/{id}` |
| `/security-guidance` | Security guidance (static text, no external links) | Public | none |
| `/403` | Forbidden | Any | none |
| `/` | Redirect to the landing page | Signed in | none (the landing page loads global announcements) |
| `/announcements` | Global announcements (read) | Any signed-in user | `GET /announcements/global` |
| `/student/courses` | My courses (active and completed, "read-only" chip) | Student | `GET /student/offerings`, `GET /announcements/global` (newest 3) |
| `/student/submissions` | My submissions and download | Student | `GET /student/submissions`, `GET /student/submissions/{submissionId}/download` |
| `/student/grades` | My grades (published only) | Student | `GET /student/grades` |
| `/staff/offerings` | Teaching offerings | TA, Lecturer | `GET /staff/offerings`, `GET /announcements/global` (newest 3) |
| `/offerings/:offeringId/weeks` | Weeks grid: one card per week (Week 1 to 12, with dates, a decorative pattern and "N materials · N assignments"), the current week marked "This week", then a "General" card for content with no week (students see it only when it holds something) | Student, TA, Lecturer (the prefix also lets a Course Director in, but the page shows nothing for that role and makes no request) | `GET /offerings/{offeringId}/materials`, `GET /offerings/{offeringId}/assignments` (both scanned in full to count per week) |
| `/offerings/:offeringId/weeks/:week` | One week (`:week` is `1` to the week count, or `general`): its materials (download; staff: visibility chip, Hide/Show, delete), then its assignments (submission points) with Graded/Ungraded badges. Staff get "Upload material" and "New assignment" with this week preselected. Any other `:week` value shows "This week does not exist." | Student, TA, Lecturer | `GET /offerings/{offeringId}/materials`, `GET .../materials/{materialId}/download`, `POST .../materials` (TA, Lecturer), `PATCH .../materials/{materialId}/visibility` (TA, Lecturer), `DELETE .../materials/{materialId}` (TA, Lecturer), `GET /offerings/{offeringId}/assignments`, `POST .../assignments` (TA, Lecturer) |
| `/offerings/:offeringId/materials`, `/offerings/:offeringId/assignments` | Old addresses: redirect to `/offerings/:offeringId/weeks` | Same as the weeks grid | none |
| `/offerings/:offeringId/announcements` | Offering announcements | Student, TA, Lecturer | `GET /offerings/{offeringId}/announcements`, `POST .../announcements` (TA, Lecturer), `DELETE .../announcements/{announcementId}` (TA, Lecturer) |
| `/offerings/:offeringId/gradebook` | Gradebook (read-only): one row per student (sticky name column), one column per assignment (title, weight or "Ungraded", maximum mark), then Overall ("Provisional" while drafts count, or "No grades yet") and a Pass/Fail chip. The page only shows what the server sends and works out nothing. Paged (25 students). TA and Lecturer see published and draft marks; the Course Director sees published only (the server decides). The tab is for TA, Lecturer and Course Director; a student on this route gets a fixed note and no request | TA, Lecturer, Course Director (the prefix also lets a student in, but the shell shows a note and makes no request) | `GET /offerings/{offeringId}/gradebook?page=&pageSize=` |
| `/offerings/:offeringId/assignments/:assignmentId` | Assignment detail: submit (student), own attempts, edit (TA, Lecturer). "Back to week" returns to the assignment's week (General when it has none) | Student, TA, Lecturer | `GET /offerings/{offeringId}/assignments` (no single-assignment route exists), `POST .../assignments/{assignmentId}/submissions` (active student), `GET /student/submissions` (own attempts, filtered in the client) |
| `/offerings/:offeringId/assignments/:assignmentId/submissions` | Submissions table and grading | TA, Lecturer, Course Director (the page checks `roleIn(offeringId)`) | `GET .../assignments/{assignmentId}/submissions`, `GET /offerings/{offeringId}/submissions/{submissionId}/download`, `PUT .../submissions/{submissionId}/grade` (TA, Lecturer), `POST .../assignments/{assignmentId}/grades/publish` (Lecturer), `PATCH .../grade` (Course Director) |
| `/director/offerings` | Directed offerings (paged) | Course Director | `GET /director/offerings`, `GET /announcements/global` (newest 3) |
| `/director/courses/new` | Create course | Course Director | `GET /departments`, `POST /courses` |
| `/director/courses/:courseId/offerings/new` | Create offering (academic year, Semester 1 or Semester 2, passing grade; the dates are calculated and shown read-only: Semester 1 is 15 Sep to 15 Dec of the first year, Semester 2 is 15 Jan to 15 Apr of the second year) | Course Director | `POST /courses/{courseId}/offerings`, then `GET /me` (picks up the new course-scoped CD row) |
| `/director/offerings/:offeringId/assignments` | Assignments for grading (D98) | Course Director | `GET /director/offerings/{offeringId}/assignments` |
| `/director/offerings/:offeringId/staff` | Offering staff | Course Director | `GET /offerings/{offeringId}/staff`, `POST .../staff`, `DELETE .../staff/{userId}/{role}`, `GET /staff-directory` |
| `/students-admin/offerings` | Offerings list (code, title, year, term) | Students Admin | `GET /students-admin/offerings`, `GET /announcements/global` (newest 3) |
| `/students-admin/offerings/:offeringId/enrolments` | Enrolments | Students Admin | `GET /students-admin/offerings/{offeringId}/enrolments`, `GET /students-admin/students`, `POST .../enrolments`, `PATCH /students-admin/enrolments/{enrolmentId}` |
| `/students-admin/students/accounts` | Student accounts: search, create (the System Admin users page, student accounts only; no roles column, no announcements panel) | Students Admin | `GET /students-admin/students/accounts`, `POST /students-admin/students/accounts` |
| `/students-admin/students/accounts/:id` | Student account detail (profile, status, temporary password, force logout; no roles, no access report) | Students Admin | `PATCH /students-admin/students/accounts/{id}`, `POST .../{id}/temporary-password`, `POST .../{id}/sessions/revoke` |
| `/admin/users` | Users: search, create | System Admin | `GET /admin/users`, `POST /admin/users`, `GET /departments`, `GET /announcements/global` (newest 3) |
| `/admin/users/:id` | User detail | System Admin | `PATCH /admin/users/{id}`, `POST /admin/users/{id}/roles`, `DELETE /admin/users/{id}/roles/{role}`, `POST /admin/users/{id}/temporary-password`, `POST /admin/users/{id}/sessions/revoke` |
| `/admin/announcements` | Global announcements: create, delete | System Admin | `GET /announcements/global`, `POST /announcements/global`, `DELETE /announcements/global/{announcementId}` |
| `/admin/security/incidents` | Security incidents | System Admin | `GET /admin/security/incidents` |
| `/admin/security/login-attempts` | Login attempts | System Admin | `GET /admin/security/login-attempts` |
| `/admin/security/audit-logs` | Audit log | System Admin | `GET /admin/security/audit-logs` |
| `/admin/reports/access` | Access report and CSV download | System Admin | `GET /admin/reports/access`, `GET /admin/reports/access.csv` (anchor download) |

Notes on missing read routes:

- There is no route to read one offering, one assignment or one user. Pages that need a title (offering header, assignment detail, user detail) take the item from the list they came from (passed with the route) or, after a browser refresh, search the same list again by id. The role that owns the list is the role that may open the page.
- The student account detail page has no `GET` of one account either: it finds the student again in `GET /students-admin/students/accounts?q=...`. A target that is not a student account answers `404 student_account.not_found` and the page shows the not-found view.
- The user detail page has no `GET /admin/users/{id}`. After a refresh it finds the user again with `GET /admin/users?q=...` from the list.

### 6.4 Guard prefix table

| Prefix (whole segment) | Allowed roles |
|---|---|
| `/student` | Student |
| `/staff` | TA, Lecturer |
| `/director` | Course Director |
| `/students-admin` | Students Admin |
| `/admin` | System Admin |
| `/offerings` | Student, TA, Lecturer, Course Director |

Every new prefix needs a guard entry and a routing test. The test checks 6 roles against every prefix: allowed, `/403` or `/login`.

### 6.5 Guards are UX only

The guard and the hidden buttons only make the app easier to use. The **server is the real enforcement**: every route checks the session, the role, the course scope and the CSRF token, and answers `401`, `403` or `404`. Every page handles `403` and `404` from the API with a message, because roles can change while a page is open (`GET /api/me` shows roles "valid now", for UI routing only). The client never trusts its own role check for security.

---

## 7. Navigation per role

### 7.1 Menu items

| Role | Menu items |
|---|---|
| Student | My courses, My submissions, My grades, Announcements, Account, Security guidance |
| TA | Teaching offerings, Announcements, Account, Security guidance |
| Lecturer | Teaching offerings, Announcements, Account, Security guidance |
| Course Director | Directed offerings, Create course, Announcements, Account, Security guidance |
| Students Admin | Offerings (enrolments), Student accounts, Announcements, Account, Security guidance |
| System Admin | Users, Global announcements, Incidents, Login attempts, Audit log, Access report, Announcements, Account, Security guidance |

The offering tabs (Weeks, Announcements) appear inside an offering for Student, TA and Lecturer. Materials and assignments live inside the week cards; "Open" on My courses and Teaching goes to the weeks grid. Course Director offering actions are "Staff" and "Assignments for grading" (the D98 list, then the submissions list). Students Admin and System Admin menus have no link to course content, submissions or grades.

### 7.2 Role switcher

A user can hold several global roles, for example Lecturer and Student, or Course Director and Lecturer. When the user has more than one global role, `AppScaffold` shows a role switcher in the menu.

- The chosen role only changes which **menu items** are shown and which landing page opens.
- The choice is held in memory only (never `localStorage`). After a refresh, the landing priority picks the role again.
- The switcher does not give any permission. The server decides on every call.

### 7.3 `AppScaffold` per breakpoint

| Window class | Width | Navigation | Content |
|---|---|---|---|
| compact | below 600 | `Drawer` (menu button in the app bar) | One column, tables become cards |
| medium | 600 to 839 | `Drawer` | `DataTable` (scrolls sideways if wider) |
| expanded | 840 to 1199 | `NavigationRail` | `DataTable`, content centred |
| large | 1200 and above | Extended `NavigationRail` (icons and labels) | Content centred, maximum width 1200 |

The app bar also holds the user menu (name, role switcher, Account, Logout). Only shared widgets in `core/ui/widgets` read the screen size. Pages never use `MediaQuery` directly.

---

## 8. Per-role journeys

How to read the tables:

- "Success" is what the user sees. "Possible errors" gives status, code and what the UI shows.
- Messages in quotes come from section 11. "NotFound message" means "This item was not found or you do not have access to it." "Forbidden message" means "You do not have permission to do this."
- A paged list is `{items, page, pageSize, totalCount, totalPages}` with pageSize 1 to 100 (FD8). A `400` on a page size cannot happen from the UI because the page size is fixed in the `PagedTable`.
- Every page also handles `401` (flow 4.6) and `403 password.change_required` (flow 4.3).

### 8.1 Student

Rules:

- A student with a **completed** enrolment is **read-only**: the student can read materials, assignments and announcements, download files, and see published grades, but **cannot submit**. The offering list has `readOnly: true` for these offerings. The submit button is **not shown** when `readOnly` is true. (If the server is asked anyway, it answers `403`.)
- A withdrawn student gets `404` on the offering (not linked) and no longer sees it in the list.
- The student sees **published** grades only. The "My submissions" screen has no grade, mark or status at all.

| Screen | User action | API call | Success | Possible errors |
|---|---|---|---|---|
| My courses | Open the page | `GET /api/student/offerings` | Cards or table with course, year, term, dates, "Read-only" chip when `readOnly` | `403`: Forbidden message |
| Offering: weeks | Open the Weeks tab | `GET /api/offerings/{offeringId}/materials`, `GET /api/offerings/{offeringId}/assignments` | Week cards with dates and counts; "This week" on the current one. Only materials visible now are counted. | `404`: NotFound message (withdrawn or not linked) |
| Offering: one week | Click a week card | (the lists above, filtered to that week in the client) | Materials (title, type, size, SHA-256, date), then assignments by due date (title, Graded x% or Ungraded, due, max mark, Overdue) | `404`: NotFound message |
| Offering: materials | Click Download | `GET /api/offerings/{offeringId}/materials/{materialId}/download` | Browser saves the file (`Content-Disposition: attachment`) | `404`: the browser shows a failed download (unknown, deleted, hidden or missing file) |
| Offering: announcements | Open the Announcements tab | `GET /api/offerings/{offeringId}/announcements` | Newest first, plain text | `404`: NotFound message |
| Assignment detail | Pick a file and press Submit (section 10) | `POST /api/offerings/{offeringId}/assignments/{assignmentId}/submissions` (multipart) | `201`: receipt (attempt number, SHA-256 shortened, time, "Submitted late" if `isLate`) | `400 upload.file_required`, `upload.extension_not_allowed`, `upload.double_extension`, `upload.empty`, `upload.signature_mismatch`, `upload.text_invalid`, `upload.single_file_only`: file field message. `413 upload.too_large`: "The file is too large (maximum 25 MB)." `429`: rate-limit message. `403` (completed): Forbidden message. `404` (withdrawn, not enrolled or assignment of another offering): NotFound message |
| Assignment detail | See own attempts | `GET /api/student/submissions` (filtered by assignment in the client) | List of attempts | `403`: Forbidden message |
| My submissions | Open the page, Download | `GET /api/student/submissions`, `GET /api/student/submissions/{submissionId}/download` | List with file name, attempt, size, SHA-256, time, "Late" chip. File is saved. | Download `404`: failed download (not own, unknown, or withdrawn enrolment) |
| My grades | Open the page | `GET /api/student/grades` | Table: assignment, attempt, mark / max, feedback, released date | `403`: Forbidden message |
| Home and `/announcements` | Open | `GET /api/announcements/global` | Newest 3 on the landing page, full list on `/announcements` | none specific |

### 8.2 TA

Rules: a TA can upload and delete materials, create and edit assignments, post announcements, download submissions and write **draft** grades. A TA has **no Publish button** anywhere. A TA cannot change a grade after it is published.

| Screen | User action | API call | Success | Possible errors |
|---|---|---|---|---|
| Teaching offerings | Open the page | `GET /api/staff/offerings` | List with the role (`TA`) per offering | `403`: Forbidden message |
| Week page | Upload (title, optional "visible from", hide from students, week preselected from the page, file) | `POST /api/offerings/{offeringId}/materials` (multipart, text fields first, file last) | `201`: the list reloads | `400` with an `upload.*` code or field errors: message under the field. `413 upload.too_large`: too-large message. `429`: rate-limit message. `403`: Forbidden message. `404`: NotFound message |
| Week page | Delete a material | `DELETE /api/offerings/{offeringId}/materials/{materialId}` (after a confirm dialog) | `204`: the row disappears (soft delete) | `404`: NotFound message |
| Week page | New assignment (week preselected from the page) | `POST /api/offerings/{offeringId}/assignments` | `201`: list reloads | `400`: field errors (title, due date, max mark above 0 and up to 999.99) |
| Assignment detail | Edit | `PUT /api/offerings/{offeringId}/assignments/{assignmentId}` | `200` | `400`: field errors. `404`: assignment of another offering |
| Announcements | Create, delete | `POST /api/offerings/{offeringId}/announcements`, `DELETE .../announcements/{announcementId}` | `201`, `204` | `400`: field errors. `404`: NotFound message |
| Submissions table | Open | `GET /api/offerings/{offeringId}/assignments/{assignmentId}/submissions` | Table: student, university id, attempt, file, size, SHA-256, time, late, grade chip | `404`: assignment of another offering |
| Submissions table | Download a file | `GET /api/offerings/{offeringId}/submissions/{submissionId}/download` | File saved | `404`: failed download |
| Grade editor | Save a draft | `PUT /api/offerings/{offeringId}/submissions/{submissionId}/grade` `{ mark, feedback? }` | `200`: draft saved (the row shows "Draft" and the new `etag`) | `400`: mark outside 0 to the assignment's max or more than 2 decimals, shown under the field. `409 grade.published_locked`: "This grade is already published and can no longer be changed here." The editor closes and the list reloads. `404`: NotFound message. `403`: Forbidden message |

### 8.3 Lecturer

A Lecturer has everything a TA has, plus:

| Screen | User action | API call | Success | Possible errors |
|---|---|---|---|---|
| Submissions table | "Publish all drafts" | A confirm dialog states the count ("Publish N draft grades? Students will see them."), then `POST /api/offerings/{offeringId}/assignments/{assignmentId}/grades/publish` | `200 { assignmentId, publishedCount, submissionIds }`: message "Published N grades.". The list and the offering announcements reload. | `404`: assignment of another offering. `409 grade.ungraded_submissions`: "Some submissions have no grade yet...". `403`: Forbidden message |

The button "Publish all drafts" is disabled, with the reason written next to it, when any student's latest submission has no grade, or when there is no draft. The counts come from a bounded scan of the submissions (at most 1000). Bulk publish is all or nothing on the server (one save).

### 8.4 Course Director (CD)

Rules:

- A CD **edits only published grades**, with `If-Match` set to the grade's `etag` (FD6).
- A CD has **no Publish**, **no materials**, **no upload**, and cannot edit draft grades. The server answers `403` on every materials, assignments (list) and per-offering announcements route for a CD.
- **B1 (resolved, backend D98):** a CD still gets `403` on `GET /api/offerings/{offeringId}/assignments` (`ViewContent`, separation of duties). Instead the CD uses `GET /api/director/offerings/{offeringId}/assignments` (policy `CourseDirector` + scope `ViewSubmissions`): paged items `{ id, offeringId, title, dueAt, maxMark }` with no instructions. Another director gets `404`. That list gives the assignment ids and `maxMark` for the submissions and grade-edit journey below.
- **B2:** there is no "my courses" list for a CD. A course is only reachable through its offerings (`OfferingDto.courseId`). So after "Create course" the UI goes **straight to "Create offering"** for the new course. A course with no offering cannot be found again.

| Screen | User action | API call | Success | Possible errors |
|---|---|---|---|---|
| Directed offerings | Open the page | `GET /api/director/offerings` | Paged list (code, title, year, term, dates) | `403`: Forbidden message |
| Create course | Open the form (pick department and programme) | `GET /api/departments` | Pickers filled from `{ id, code, name, programmes }` | `403`: Forbidden message |
| Create course | Submit `{ code, title, credits, description?, programmeId? }` (the department is the director's own from `GET /me`, shown read-only; a director with no department sees a message and cannot submit, the server answers `422 course_director.no_department`) | `POST /api/courses` | `201`: go to `/director/courses/{courseId}/offerings/new` (B2) | `400`: invalid fields, unknown department or programme, programme of another department. `409`: "This course code is already used." `403`: the database shows no valid CourseDirector role, Forbidden message |
| Create offering | Submit `{ academicYear (YYYY/YY), term (Semester 1 or Semester 2), passingGrade? }` (no dates: the server calculates them) | `POST /api/courses/{courseId}/offerings` | `201`: go to `/director/offerings` | `400`: field errors. `404`: not your course or unknown course. `409`: "An offering for this course, year and term already exists." |
| Offering staff | Open | `GET /api/offerings/{offeringId}/staff` | List: name, university id, role, valid from, valid until (no email) | `404`: not linked |
| Offering staff | Search a person | `GET /api/staff-directory?role=&q=` | Paged `{ id, fullName, universityId }` (search by name or university id only) | `400`: bad role or page size |
| Offering staff | Assign `{ userId, role: TA or Lecturer, validUntil? }` | `POST /api/offerings/{offeringId}/staff` | `201`: list reloads | `400`: other role, missing user id, past end date. `404`: the person cannot be staffed, or the offering is not linked. `409 staff.self_grading`: "This person is a student of this offering and cannot also be staff." `409` (already assigned): "This person already has this role on the offering." |
| Offering staff | End an assignment | `DELETE /api/offerings/{offeringId}/staff/{userId}/{role}` (confirm dialog) | `204`: row shows an end date or disappears. It is effective at once. | `400`: role is not TA or Lecturer. `404`: not held or not linked |
| Assignments for grading (D98) | Open from a directed offering | `GET /api/director/offerings/{offeringId}/assignments` | Paged list: title, due date, max mark | `404`: not your offering |
| Submissions list | Open | `GET /api/offerings/{offeringId}/assignments/{assignmentId}/submissions` | Table with grades and their `etag` | `404`: assignment of another offering |
| Submissions list | Download | `GET /api/offerings/{offeringId}/submissions/{submissionId}/download` | File saved | `404`: failed download |
| Grade edit, published grades only | Save `{ mark?, feedback? }` with header `If-Match: <etag>` | `PATCH /api/offerings/{offeringId}/submissions/{submissionId}/grade` | `200`: new `etag`, the row updates | `409 grade.version_conflict`: "This grade was changed by someone else. Reload and try again." then the list reloads. `428 grade.if_match_required`: "Reload and try again." then reload. `409 grade.not_published`: "Only published grades can be edited." `400`: bad mark, or a malformed `If-Match`. `404`: no grade or another offering. `403`: Forbidden message |

### 8.5 Students Admin

Rules: the Students Admin sees **only** course code, title, year and term of offerings. There are **no links to content**, submissions or grades anywhere.

Allowed status moves (D11): active to withdrawn, active to completed, withdrawn to active. Nothing moves out of completed. The status menu shows only these moves.

| Screen | User action | API call | Success | Possible errors |
|---|---|---|---|---|
| Offerings | Open | `GET /api/students-admin/offerings` | Paged list (code, title, year, term) | `403`: Forbidden message |
| Enrolments | Open, filter by status (active, withdrawn, completed) | `GET /api/students-admin/offerings/{offeringId}/enrolments?status=` | Paged list: name, university id, status, enrolled date (no email) | `400`: bad status. `404`: unknown offering |
| Enrolments | Find a student | `GET /api/students-admin/students?q=` | Paged `{ id, fullName, universityId }` (search is at most 100 characters) | `400`: invalid search text |
| Enrolments | Add the student | `POST /api/students-admin/offerings/{offeringId}/enrolments` `{ studentId }` | `201`: the list reloads | `400`: missing id. `404 student.target_not_found`: "This person cannot be enrolled." `404`: unknown offering. `409 enrolment.self_grading`: "This person is staff on this offering and cannot be enrolled." (Students Admin screens; `failure_messages.dart` keeps the general wording) `409 enrolment.exists`: "This student already has an enrolment on this offering (any status)." |
| Enrolments | Change status | `PATCH /api/students-admin/enrolments/{enrolmentId}` `{ status }` | `200`: row updates | `400`: bad status text. `404`: unknown enrolment. `409 enrolment.invalid_transition`: "This status change is not allowed." `409 enrolment.self_grading`: as above. `409 enrolment.student_not_eligible`: "This student is not eligible (inactive or no longer a student)." |

#### Student accounts (D101)

The Students Admin has the System Admin's user screens for **student accounts only**: the same pages and view models, switched by `AccountsScope.students` (data source paths, texts and routes; the admin screens stay `AccountsScope.admin`). Differences from section 8.6: the create form has no role picker (the account is always a Student: the request has no `role` key) and no department picker (`GET /departments` is closed to the Students Admin), the page has no roles section and no access report link, and there is no announcements panel. The temporary password rules are the same: shown once in `OneTimeSecretDialog` (72 hours, must be changed at first sign-in), then cleared, never kept in a provider. None of these pages links to course content, submissions or grades.

| Screen | User action | API call | Success | Possible errors |
|---|---|---|---|---|
| Student accounts | Search, page | `GET /api/students-admin/students/accounts?q=&page=&pageSize=` | Paged list (name, email, university id, status) of student accounts only | `400`: bad paging or search text |
| Student accounts | Create `{ email, fullName, universityId?, departmentId? }` | `POST /api/students-admin/students/accounts` | `201 { user, temporaryPassword, temporaryPasswordExpiresAt }`: the dialog shows the password once | `400`: field errors. `409`: "This email or university id is already used." |
| Student account | Edit name or university id, activate or deactivate | `PATCH /api/students-admin/students/accounts/{id}` | `200`: the page updates (deactivating ends all sessions) | `400`: empty or invalid body. `404 student_account.not_found`: not a student account (also staff, admins and yourself) |
| Student account | Reset temporary password | `POST /api/students-admin/students/accounts/{id}/temporary-password` (confirm dialog, no body) | `200 { userId, temporaryPassword, temporaryPasswordExpiresAt }`: shown once; all sessions of that student end | `409 user.inactive`: "This user is deactivated. Activate the user first." `404 student_account.not_found` |
| Student account | Force logout | `POST /api/students-admin/students/accounts/{id}/sessions/revoke` | `200 { revokedCount }`: "N sessions ended." | `404 student_account.not_found` |

### 8.6 System Admin

Rules:

- The System Admin sees **no grade values** and **no course content** anywhere. Audit rows for grades show action and record id only (the server sends `null` values).
- The temporary password appears **once** in `OneTimeSecretDialog` (with `SelectableText`), and then it is **cleared from memory**. It is never kept in a provider's state after the dialog closes, never logged and never written in the URL or storage.
- Create and reset share the same dialog. The dialog says the password is valid for 72 hours and must be changed at first login.

| Screen | User action | API call | Success | Possible errors |
|---|---|---|---|---|
| Users | Search, page | `GET /api/admin/users?q=&page=&pageSize=` | Paged list (name, email, university id, active, must change, locked, roles) | `400`: bad paging |
| Users | Create `{ email, fullName, role?, universityId?, departmentId? }` (role marker Student, TA or Lecturer) | `POST /api/admin/users` | `201 { user, temporaryPassword, temporaryPasswordExpiresAt }`: the dialog shows the password once, then it is cleared | `400`: field errors. `409`: "This email or university id is already used." |
| User detail | Edit name, university id, department, or activate or deactivate | `PATCH /api/admin/users/{id}` | `200`: the page updates (deactivating ends all sessions of that user) | `400`: empty or invalid body. `404`: unknown id. `409`: "You cannot deactivate the last active System Admin." |
| User detail | Assign CourseDirector, StudentsAdmin or SystemAdmin | `POST /api/admin/users/{id}/roles` `{ role }` | `200` | `400`: role not assignable here. `404`: unknown id. `409`: "This user already has this role, or is deactivated." |
| User detail | Revoke one of those roles | `DELETE /api/admin/users/{id}/roles/{role}` (confirm dialog) | `204` (the user's sessions end) | `400`: role not assignable here. `404`: not held or unknown id. `409`: "You cannot remove the last active System Admin." |
| User detail | Reset temporary password | `POST /api/admin/users/{id}/temporary-password` (confirm dialog, no body) | `200 { userId, temporaryPassword, temporaryPasswordExpiresAt }`: the dialog shows the password once. All sessions of that user are revoked. | `409 user.self_reset`: "You cannot reset your own temporary password. Ask another System Admin, or change it on your account page." `409 user.inactive`: "This user is deactivated. Activate the user first." `404`: unknown id |
| User detail | Force logout | `POST /api/admin/users/{id}/sessions/revoke` | `200 { revokedCount }`: "N sessions ended." | `404`: unknown id |
| Global announcements | Create `{ title, body }`, delete | `POST /api/announcements/global`, `DELETE /api/announcements/global/{announcementId}` | `201`, `204` | `400`: field errors (title up to 200, body up to 10000). `404`: unknown id or an offering announcement id |
| Incidents | Filter (date range, type, user, IP) | `GET /api/admin/security/incidents?from=&to=&type=&userId=&ip=&page=&pageSize=` | Paged table, newest first | `400`: window longer than 90 days, `from` not before `to`, bad type, IP or date, or paging past 10 000 rows |
| Login attempts | Filter (date range, email, IP, outcome success or failure) | `GET /api/admin/security/login-attempts?...` | Paged table | `400`: same window and paging rules |
| Audit log | Filter (date range, action, user, entity type, IP) | `GET /api/admin/security/audit-logs?...` | Paged table. `oldValues` and `newValues` as plain text (or empty). | `400`: same window and paging rules |
| Access report | Pick a window and optional user | `GET /api/admin/reports/access?from=&to=&userId=&page=&pageSize=` | One section per user (roles, sessions, login attempts, privileged actions, access denied count) | `400`: window or paging. `404`: unknown `userId` |
| Access report | Download CSV | `GET /api/admin/reports/access.csv?from=&to=&userId=` (anchor) | File `access-report-YYYY-MM-DD.csv` is saved | `400 report.too_large`: "The report is too large. Choose a shorter date range or a filter." `404`: unknown `userId` |

Every security report call is written to the audit log by the server (`report.view` or `report.export`). The window default is the last 7 days. `from` is inclusive and `to` is exclusive. The client checks that the window is at most 90 days before sending (usability only).

---

## 9. Grade lifecycle

```mermaid
stateDiagram-v2
    [*] --> None : submission exists, no grade
    None --> Draft : PUT grade by TA or Lecturer
    Draft --> Draft : PUT grade again (editable)
    Draft --> Published : POST publish by Lecturer (single or bulk)
    Published --> Published : PATCH grade by Course Director with If-Match (new etag)
    Published --> Published : PUT grade by TA or Lecturer answers 409 grade.published_locked

    state "No grade" as None
    state "Draft" as Draft
    state "Published" as Published
```

A published grade never goes back to a draft.

| State | TA | Lecturer | Course Director | Student |
|---|---|---|---|---|
| No grade | Sees the submission, can write a draft | Same as TA | Sees the submission (via the D98 assignment list) | Sees the submission in "My submissions" with no grade |
| Draft | Sees and edits the draft (`PUT`) | Sees, edits (`PUT`), publishes | Sees the "Draft" chip. No edit button. (`PATCH` would give `409 grade.not_published`.) | Sees nothing about the grade |
| Published | Sees it, read-only (no editor). `PUT` would give `409 grade.published_locked`. | Same as TA, read-only | Edits with `PATCH` and `If-Match` = `etag`. A stale `etag` gives `409 grade.version_conflict`, a missing one `428 grade.if_match_required`. | Sees mark / max, feedback and released date in "My grades" |

Notes:

- `GradeDto` is `(id, submissionId, mark, feedback, status, gradedBy, updatedAt, releasedAt, etag)`. It has **no `maxMark`**. Staff get the maximum from the assignment list (`maxMark`). The student grade list carries `maxMark` itself.
- The `etag` comes with every grade in the staff submissions list, and in the `ETag` header of `PUT`, publish and `PATCH`. It changes on every save. The client sends it back unchanged as `If-Match`.
- The server checks the mark (0 up to the assignment maximum, at most 2 decimals). The client checks the same for early feedback.

---

## 10. Upload and download

### 10.1 Upload

```mermaid
flowchart TD
    A["User taps Choose file"] --> B["file_picker 13<br/>FilePicker.pickFile(type: custom); bytes read with readAsBytes() at upload"]
    B --> C{"Client checks (UX only)<br/>bytes read? size at most 25 MB?<br/>extension in allow-list?"}
    C -- "fail" --> C1["Field error under the picker<br/>no request is sent"]
    C -- "pass" --> D["Build FormData<br/>text fields FIRST (materials: title, visibleFrom, hidden, week)<br/>file part LAST"]
    D --> E["POST multipart with X-XSRF-TOKEN<br/>progress bar from onSendProgress<br/>submit button disabled"]
    E --> F{"Server checks<br/>size, extension, magic bytes,<br/>double extension, text validity"}
    F -- "201" --> G["Show the receipt"]
    F -- "400 upload.*" --> H["Field message by code"]
    F -- "413 upload.too_large" --> I["File too large message"]
    F -- "429" --> J["Rate-limit message"]
```

- **Allow-list (client, UX only):** `.pdf .docx .pptx .xlsx .zip .txt .png .jpg` (not `.jpeg`). **Size:** at most 25 MB (26 214 400 bytes by default on the server). Both values live in `AppConfig`.
- **Order:** text fields first, the file last, and nothing after it. If a client sends the file first and a field after it, the server answers `400 upload.single_file_only`. For a student submission there are no text fields (the server ignores them).
- **Server checks (real enforcement):** the extension must match the first bytes of the file (magic bytes), the client `Content-Type` is ignored, hidden double extensions such as `invoice.exe.pdf` are refused, a `.txt` must be valid UTF-8 text, zip files are never opened. Every refusal is written to the audit log.
- **The receipt** (`201`) shows: the attempt number (`attemptNo`), the SHA-256 shortened to its first 12 characters (the full value is in a `SelectableText`), the time (`submittedAt`) shown in local time, and "Submitted late" when `isLate` is true. The server decides `isLate`. Before sending, the page shows "This submission will be marked late" if now is after the due date (a hint only).
- **Upload errors by code** (all shown under the file picker, never raw server text):

| Status and code | Message |
|---|---|
| `400 upload.file_required` | "Choose a file." |
| `400 upload.extension_not_allowed` | "This file type is not allowed." |
| `400 upload.double_extension` | "This file name is not allowed." |
| `400 upload.empty` | "The file is empty." |
| `400 upload.signature_mismatch` | "The file content does not match its type." |
| `400 upload.text_invalid` | "The text file is not valid text." |
| `400 upload.single_file_only` | "Send one file only." |
| `413 upload.too_large` | "The file is too large (maximum 25 MB)." |
| `429` | "Too many attempts. Please wait a minute and try again." |

### 10.2 Download

```mermaid
sequenceDiagram
    autonumber
    participant V as View
    participant FD as file_download.dart
    participant B as Browser
    participant S as Server
    V->>FD: downloadViaBrowser(ApiPaths.materialDownload(...))
    FD->>B: create an anchor element, href = API path, download attribute, click()
    B->>S: GET /api/... (the browser adds the session cookie, no CSRF needed for GET)
    S-->>B: 200 + Content-Disposition: attachment, nosniff, Content-Security-Policy: sandbox, no-store
    B->>B: save the file to disk
```

- Files are **never shown inline**. There is no `Image.network` for uploads and no PDF viewer. The file name is shown with `Text` only.
- The path goes through `ApiPaths` (ids are encoded with `Uri.encodeComponent`).
- Limit to know: because the browser handles the download, the app cannot read an error status. A `404` or `401` shows as a failed download. The list hides what the user cannot download, and the pages show a short hint ("If the download does not start, reload the list.").
- The access report CSV uses the same anchor method.

---

## 11. Error handling

`failure_messages.dart` is the only place that turns a `Failure` into text. **Never show raw server text, exception strings or stack traces.** `mapDioException` builds the `Failure` from the status and the ProblemDetails `code`.

Failure classes: `NetworkFailure`, `UnauthenticatedFailure`, `ForbiddenFailure(code?)`, `NotFoundFailure(code?)`, `ConflictFailure(code?)`, `ValidationFailure(fieldErrors, code?)`, `RateLimitedFailure`, `ServerFailure(correlationId?)` (FD5).

| HTTP status (and code) | Failure class | User message | UI action |
|---|---|---|---|
| No response (network, timeout) | `NetworkFailure` | "Cannot reach the server. Check your connection and try again." | Keep the form, show the message, allow retry |
| `400` with ProblemDetails and `errors` | `ValidationFailure(fieldErrors)` | Field messages under the matching fields. Without field errors: "Please check the highlighted fields." | Show field errors, keep the form |
| `400` with `upload.*` code | `ValidationFailure({file: [...]}, code)` | Upload messages (section 10.1) | Show under the file picker |
| `400` with no body, unsafe method | CSRF failure (FD4) | none at first | Fetch a new token, retry once. If the retry fails, `ServerFailure` with "Something went wrong." |
| `401` (not login) | `UnauthenticatedFailure` | "Your session has ended. Please sign in again." | `onUnauthenticated()`, redirect to `/login?from=...` |
| `401` on `POST /api/auth/login` | `UnauthenticatedFailure` | "Invalid email or password." | Show on the login form, no redirect |
| `403` `password.change_required` | `ForbiddenFailure(code)` | none | `SessionController.refresh()`, the guard goes to `/change-password` |
| `403` (other) | `ForbiddenFailure` | "You do not have permission to do this." | Show message. Role-gated pages show the `/403` state |
| `404` | `NotFoundFailure` | "This item was not found or you do not have access to it." | Show message, reload the list |
| `404 student.target_not_found` | `NotFoundFailure(code)` | "This person cannot be enrolled." | Show in the add dialog |
| `409` (general) | `ConflictFailure` | "This record was changed by someone else. Reload and try again." | Show message, reload |
| `409 grade.published_locked` | `ConflictFailure(code)` | "This grade is already published and can no longer be changed here." | Close the editor, reload |
| `409 grade.already_published` | `ConflictFailure(code)` | "This grade is already published." | Reload |
| `409 grade.version_conflict` | `ConflictFailure(code)` | "This grade was changed by someone else. Reload and try again." | Reload the list |
| `409 grade.not_published` | `ConflictFailure(code)` | "Only published grades can be edited." | Reload |
| `409 staff.self_grading` | `ConflictFailure(code)` | "This person is a student of this offering and cannot also be staff." | Show in the assign dialog |
| `409 enrolment.self_grading` | `ConflictFailure(code)` | "This person is staff on this offering and cannot be enrolled." (Students Admin screens; `failure_messages.dart` keeps the general wording) | Show in the dialog |
| `409 enrolment.exists` | `ConflictFailure(code)` | "This student already has an enrolment on this offering (any status)." | Show in the dialog |
| `409 enrolment.invalid_transition` | `ConflictFailure(code)` | "This status change is not allowed." | Reload the row |
| `409 enrolment.student_not_eligible` | `ConflictFailure(code)` | "This student is not eligible (inactive or no longer a student)." | Show in the dialog |
| `409 user.self_reset` | `ConflictFailure(code)` | "You cannot reset your own temporary password. Ask another System Admin, or change it on your account page." | Show in the dialog |
| `409 user.inactive` | `ConflictFailure(code)` | "This user is deactivated. Activate the user first." | Show in the dialog |
| `409` on create user, create course, create offering, assign role, last System Admin | `ConflictFailure` | A message set by the action (for example "This course code is already used.") | Show in the dialog or form |
| `413 upload.too_large` | `ValidationFailure({file: [...]}, code)` | "The file is too large (maximum 25 MB)." | Show under the file picker |
| `428 grade.if_match_required` | `PreconditionRequiredFailure(code)` | "Reload and try again." | Reload the list |
| `429` | `RateLimitedFailure` | "Too many attempts. Please wait a minute and try again." (with the seconds from `Retry-After` when the browser lets the app read it) | Disable the action for that time |
| `400 report.too_large` | `ValidationFailure(code)` | "The report is too large. Choose a shorter date range or a filter." | Show on the report page |
| `5xx` or unreadable body | `ServerFailure(correlationId)` | "Something went wrong. Reference: {correlationId}" (the reference is left out when there is none) | Show message. The id comes from the body or `X-Correlation-ID` |

Other rules:

- `Retry-After` is readable in the release build (same origin). In development (cross-origin) the browser may hide it, and then the generic wait message is used.
- Global handlers: `FlutterError.onError` and `PlatformDispatcher.onError` show a generic error and write to `debugPrint` only when `kDebugMode`. Release builds use a plain "Something went wrong" error widget. No error goes to a third-party service.
- Screen readers hear important results and errors through `SemanticsService.sendAnnouncement` (`announce` is deprecated in Flutter 3.41).

---

## 12. Responsive layout and browser support

### 12.1 Breakpoints and layout

Material 3 window classes in `core/ui/breakpoints.dart`:

| Class | Width |
|---|---|
| compact | below 600 |
| medium | 600 to 839 |
| expanded | 840 to 1199 |
| large | 1200 and above |

- **Navigation:** `Drawer` below 840, `NavigationRail` from 840, extended rail from 1200 (section 7.3).
- **Content:** centred, maximum width 1200.
- **Tables:** `DataTable` from 600 (horizontal scroll if wider). Below 600 the same column definitions are shown as a card list (`PagedTable`).
- **Forms:** one column, maximum width 560.
- **Dialogs:** scrollable `AlertDialog`s at every size (F3 choice: full-screen confirm dialogs read badly).
- **No fixed heights.** The layout works at 200% text scale and at browser zoom.
- **Dark mode:** light and dark follow the system setting (`ThemeMode.system`), one seed colour `#1F4E79`, Material 3.
- Status is never shown by colour alone: chips carry words ("Published", "Draft", "Late", "Read-only").

### 12.2 Browser behaviour

| Topic | Behaviour |
|---|---|
| Deep link and refresh | `usePathUrlStrategy()` gives clean URLs. Kestrel falls back to `index.html`. The splash keeps the URL until `GET /api/me` answers. |
| Back and forward | Handled by `go_router`. |
| Page titles | One `Title` per route (for example "My grades - SecureLearn"). |
| Keyboard | Everything can be done with the keyboard. Enter submits forms. Esc closes dialogs. Focus order follows the layout. Dialogs keep focus inside. |
| Text selection | `SelectableText` for hashes and the one-time password. |
| Private mode | Nothing depends on `localStorage` or cookies set by Dart, so the app works in private windows. |
| Screen readers | `ensureSemantics()` is called at start. Every `TextFormField` has a label and every `IconButton` has a tooltip. |
| Tap targets | At least 48 by 48. |

### 12.3 Supported browsers and renderer

- **Supported:** the latest 2 versions of Chrome, Edge, Firefox and Safari (macOS and iOS), and Chrome on Android. `<noscript>` text covers anything else.
- **Renderer:** CanvasKit is the default. In F11, `--wasm` (skwasm) is tested. It falls back to CanvasKit where WasmGC is missing, and the backend CSP already allows `'wasm-unsafe-eval'`. The faster one that passes is kept.
- **Fonts (FD9):** only Roboto is bundled, as the theme font (the app has no Arabic text). The CSP blocks `fonts.gstatic.com`, so CanvasKit cannot fetch other fonts. Characters outside Roboto (Arabic, CJK, emoji) may show as empty boxes. This is accepted.

---

## 13. Security controls map

Test names are planned and follow the phases in `DEVELOPMENT_PLAN.md`. "F11 sweep" is the grep checklist from guidelines section 22. "DevTools check" is the manual check in the plan's verification list.

| Security rule | Planned file(s) | Test that proves it |
|---|---|---|
| Session cookie cannot be read by the app (HttpOnly, set by the server) | `core/network/api_client.dart` (no cookie jar, no `document.cookie`, `cookie_jar` not in `pubspec.yaml`) | F11 sweep and DevTools check (cookie shows HttpOnly) |
| No token storage (no `localStorage`, `sessionStorage`, IndexedDB, `shared_preferences`, `flutter_secure_storage`) | `core/auth/session_controller.dart`, `core/network/csrf_interceptor.dart` (memory only) | F11 sweep (grep for storage APIs). DevTools check (storage is empty) |
| CSRF header on unsafe methods only, retry once, reset on login, logout and expiry | `core/network/csrf_interceptor.dart`, `core/auth/session_controller.dart` | `test/core/network/csrf_interceptor_test.dart`: header only on POST, PUT, PATCH, DELETE. Retry once and never loop. Reset. |
| No CORS in release (same origin, empty base URL) | `core/config/app_config.dart`, `main.dart` (FD1 guard), `core/network/api_client.dart` | Config test for the FD1 guard. Release build check: with `API_BASE_URL` the app refuses to start |
| CSP-compatible build `flutter build web --release --csp --no-web-resources-cdn` | `web/index.html`, `web/flutter_bootstrap.js`, bundled fonts in `assets/fonts/` | F1 release build. F11 `tool/serve_csp.dart` run: no violations in the console |
| No inline scripts, no CSP `<meta>` in `index.html` | `web/index.html` | F11 sweep. F11 CSP run |
| XSS: user text shown with `Text` or `SelectableText` only, never as HTML | All pages and widgets in `features/*/presentation` and `core/ui/widgets` | F11 sweep (no `innerHTML`, `HtmlElementView`, HTML or Markdown renderers) |
| Safe redirects (`?from=`) | `core/routing/safe_redirect.dart`, `core/routing/role_guard.dart` | Routing test: `//evil.com`, `https://...` and unknown paths are rejected |
| `Uri.encodeComponent` on every id in a path | `core/network/api_paths.dart` | `ApiPaths` test: `../` and `/` are encoded |
| Upload checks on the client (UX) and the server (real) | `core/ui/widgets/file_pick_field.dart`, `core/validation/validators.dart`, `core/config/app_config.dart` | F5 and F6 tests: oversize, bad extension, submit disabled while uploading |
| Download as attachment through an anchor, never inline | `core/utils/file_download.dart` | F11 sweep (no `Image.network` for uploads). Manual download check in the matrix |
| No secrets client-side | `core/config/app_config.dart` (only non-secret values) | F11 sweep (no keys, tokens or test credentials, no `.env` asset). The integration test takes credentials from `--dart-define` at run time |
| No third-party network calls, no CDN | `web/index.html`, `pubspec.yaml` (no analytics, no `google_fonts`), `assets/fonts/` | F11 sweep. DevTools check: every request goes to our own host |
| Generic error messages, never raw server text | `core/error/failure_messages.dart`, `core/network/problem_details.dart` | F2 test: every status gives a `Failure` and a fixed message. No raw text in the output |
| Login failure is always generic | `features/auth/presentation/viewmodels/login_view_model.dart`, `core/error/failure_messages.dart` | F4 login ViewModel test: `401` gives "Invalid email or password." |
| Role-gated UI (UX only, the server decides) | `core/routing/role_guard.dart`, `core/ui/widgets/app_scaffold.dart`, feature pages | Routing test (6 roles by every prefix). Widget tests: a TA has no Publish button, a Lecturer has only "Publish all drafts", disabled with a reason while a submission has no grade. A CD has no Weeks tab, materials or upload links. Students Admin has no content links. System Admin has no grade values |
| Idle timeout (warning at 25 min, sign-out at 30, no pings) | `core/auth/idle_timer.dart`, `core/config/app_config.dart` | F4 test with a fake clock |
| Must-change gate in the UI | `core/routing/role_guard.dart`, `core/network/error_interceptor.dart` | F4 test: must-change forces `/change-password` on every route. `403 password.change_required` calls `refresh()` |
| One-time password is not kept | `core/ui/widgets/one_time_secret_dialog.dart`, `features/admin/presentation/viewmodels/` | F9 test: no provider state holds the secret after the dialog closes |
| Logout clears all memory | `core/auth/session_controller.dart`, `app.dart` (new `ProviderScope` key) | F4 test: session expiry and logout clear state. Widget test: the new scope has no old data |
| Retries do not hide auth errors (FD10) | `main.dart` (`ProviderScope(retry: null)`) | F3 test: a failing provider is not retried |

---

## 14. Folder map

```
lib/
  main.dart                  error handlers, semantics, URL strategy, FD1 guard, ProviderScope
  app.dart                   MaterialApp.router, theme, root scope key (rebuilt on logout)
  core/
    config/                  app_config.dart: API_BASE_URL (FD1), 25 MB, allow-list, idle minutes
    network/                 dio client, CsrfInterceptor, ErrorInterceptor, guard(), ApiPaths, ProblemDetails, Paged
    error/                   Failure classes, Result, failure_messages.dart (the only message source)
    auth/                    SessionController, SessionState, Role, idle_timer
    routing/                 app_router, routes, role_guard (roleRedirect), safe_redirect
    validation/              Validators (mirror the server limits, usability only)
    ui/                      theme, breakpoints, shared widgets (AppScaffold, AsyncValueView, PagedTable, ConfirmDialog, ErrorText, OneTimeSecretDialog, DateRangeField, FilePickField)
    utils/                   date_format (UTC in, local out), file_download (anchor)
  features/<feature>/
    data/                    datasources, models (DTOs), repositories (impl)
    domain/                  entities, repository interfaces, use cases
    presentation/            viewmodels, pages, widgets
    <feature>_providers.dart wiring, <feature>_strings.dart user texts
    auth                     login, logout, current user, password change
    account                  my sessions list and revoke
    announcements            global announcements and offering announcements
    courses                  offering lists, weeks grid and week page, materials
    assignments              week assignment list, detail, create, edit
    submissions              student submit, staff list and download
    grades                   draft, publish, CD edit, my grades
    director                 create course and offering, offering staff
    students_admin           offerings and enrolments
    admin                    users, roles, temporary passwords, global announcements
    security                 incidents, login attempts, audit logs, access report
    guidance                 static security guidance page
assets/fonts/                Roboto (bundled, Apache 2.0, with licence file)
web/                         index.html (no inline script), flutter_bootstrap.js, manifest.json
test/                        mirrors lib/
integration_test/            login, landing, logout against the dev backend
tool/serve_csp.dart          dev-only static server with the CSP header (F11, dart:io only)
docs/                        APP_FLOW.md (this file), design-decisions.md
```
