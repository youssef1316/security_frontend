# SecureLearn LMS - Frontend Guidelines (Flutter Web)

These are the rules Claude Code follows when it builds the SecureLearn LMS front end. The **source of truth** is `LMS-Milestone1-Proposal-v3.docx` (roles, privileges, security measures). The back end contract is in `BACKEND_GUIDELINES.md`. Do not contradict either one.

Key facts from the proposal that shape the front end:
- **Flutter Web only** (responsive), built to static files and **served by the same Kestrel app** as the API. The API is under relative `/api` URLs on the **same origin**, so there is **no CORS**.
- The session is an **HttpOnly, Secure, SameSite cookie**. The Flutter code **never sees or stores the session token**. There are no JWTs and nothing in localStorage.
- Every state-changing request carries an **anti-forgery (CSRF) token** in the `X-XSRF-TOKEN` header.
- The UI hides what a role cannot do, but **the server is the only real enforcement**. The UI is convenience, not security.
- There is no application MFA in scope.

The developer knows Flutter well. Keep the architecture strict, but there is no need to over-explain Flutter basics. The UI is functional and minimal: no animations, gradients or decorative assets.

---

## Table of Contents

1. Stack and Packages
2. Architecture: MVVM + Clean Architecture
3. Folder Structure (Feature-First)
4. Domain Layer: Entities, Repositories (Abstract), Use Cases
5. Data Layer: DTOs/Models, Data Sources, Repository Implementations
6. Presentation Layer: ViewModels, Views
7. State Management: Riverpod
8. Dependency Injection
9. Routing and Role-Based Guards
10. Screens per Role
11. API Client (dio), Cookies, CSRF, Auth Handling
12. Session Handling on the Web
13. Input Validation
14. Error Handling
15. No Secrets Client-Side
16. CSP, XSS and Flutter Web Build Settings
17. File Upload and Download
18. Accessibility Basics
19. Theming
20. Testing
21. Conventions
22. Rules for Claude Code (Checklist)

---

## 1. Stack and Packages

| Concern | Choice |
|---|---|
| Flutter | Latest stable channel, web target only (`flutter create --platforms=web`) |
| State + DI | `flutter_riverpod` + `riverpod_annotation` / `riverpod_generator` |
| Routing | `go_router` |
| HTTP | `dio` (browser adapter, `withCredentials` not needed for same origin) |
| Models | `freezed` + `json_serializable` |
| Functional result | A small, hand-written `Result<T>` sealed class (no `dartz`/`fpdart` required) |
| File picking | `file_picker` (web: bytes in memory) |
| Downloads | `package:web` (anchor element + Blob) |
| Testing | `flutter_test`, `mocktail`, `http_mock_adapter` (for dio) |
| Lints | `flutter_lints` + extra rules (Section 21) |

Pin versions in `pubspec.yaml` (`^x.y.z`). Commit `pubspec.lock`.

Do **not** add `shared_preferences` for auth data, `flutter_secure_storage` (on the web it is only localStorage plus WebCrypto, so it gives no real protection), `webview`, `flutter_html` / `flutter_widget_from_html` (HTML rendering is an XSS vector), or any analytics or third-party SDKs.

---

## 2. Architecture: MVVM + Clean Architecture

```
View (Widget)  --watches-->  ViewModel (Notifier/AsyncNotifier)  --calls-->  UseCase
                                                                               |
                                                                               v
                                                             Repository (abstract, domain)
                                                                               ^
                                                                               | implements
                                                     RepositoryImpl (data) -> RemoteDataSource -> ApiClient(dio)
```

Layer rules:

| Layer | Contains | May import | Must NOT import |
|---|---|---|---|
| `domain` | Entities, repository interfaces, use cases, value objects, failures | `core/` (Result, Failure), pure Dart | Flutter, dio, freezed JSON, `data/`, `presentation/` |
| `data` | DTOs (freezed+json), remote data sources, repository impls, mappers | `domain`, `core/network` | `presentation` |
| `presentation` | ViewModels, state classes, pages, widgets | `domain`, `core/ui` | `data` (except via providers in `di`) |

- Views contain **no** business logic and make **no** API calls. They render state and forward user intents to the ViewModel.
- ViewModels never touch dio or DTOs. They call use cases and map `Failure`s to UI messages.
- Use cases are single-purpose (`call()` method). They are thin, and that is fine: they make dependencies explicit and are easy to test.
- Entities are immutable (`freezed` without JSON, or plain `final` classes with `==`).

---

## 3. Folder Structure (Feature-First)

```
frontend/
  pubspec.yaml
  analysis_options.yaml
  web/
    index.html                 # minimal, no inline scripts beyond the Flutter bootstrap (Section 16)
    manifest.json
    favicon.png
  lib/
    main.dart
    app.dart                   # MaterialApp.router, theme, ProviderScope root
    core/
      config/      app_config.dart          # compile-time non-secret config (Section 15)
      network/     api_client.dart  csrf_interceptor.dart  error_interceptor.dart  api_paths.dart
      error/       failure.dart  result.dart  failure_messages.dart
      auth/        session_controller.dart  current_user.dart  role.dart  # app-wide session state
      routing/     app_router.dart  routes.dart  role_guard.dart
      validation/  validators.dart
      ui/          app_theme.dart  widgets/ (AppScaffold, AsyncValueView, ConfirmDialog, FormFieldX, DataTableX)
      utils/       date_format.dart  file_download.dart
    features/
      auth/
        data/
          datasources/ auth_remote_data_source.dart
          models/      login_request_dto.dart  me_dto.dart
          repositories/ auth_repository_impl.dart
        domain/
          entities/    app_user.dart  role_assignment.dart
          repositories/ auth_repository.dart
          usecases/    login.dart  logout.dart  get_current_user.dart  change_password.dart  activate_account.dart
        presentation/
          viewmodels/  login_view_model.dart  change_password_view_model.dart
          pages/       login_page.dart  activate_page.dart  change_password_page.dart  sessions_page.dart
          widgets/
      courses/            # student + staff views of offerings, materials, announcements
      assignments/        # list/create assignments (submission links)
      submissions/        # student submit + staff view/download
      grades/             # assign (TA/Lecturer), publish (Lecturer), edit (CD), view own (Student)
      director/           # create course/offering, assign staff
      students_admin/     # enrolments
      admin/              # users, privileged roles, sessions revoke
      security/           # incidents, login attempts, audit log, access reports (System Admin)
      guidance/           # security guidance page (proposal 6.8)
  test/
    core/ ...
    features/<feature>/{domain,data,presentation}/...
  integration_test/
```

Each feature folder mirrors `auth`: `data/{datasources,models,repositories}`, `domain/{entities,repositories,usecases}` and `presentation/{viewmodels,pages,widgets}`. Each feature also has `<feature>_providers.dart` at the feature root, which holds that feature's DI wiring.

---

## 4. Domain Layer: Entities, Repositories (Abstract), Use Cases

### 4.1 Core result and failure

```dart
// core/error/failure.dart
sealed class Failure {
  const Failure();
}
class NetworkFailure extends Failure { const NetworkFailure(); }
class UnauthenticatedFailure extends Failure { const UnauthenticatedFailure(); }   // 401
class ForbiddenFailure extends Failure { const ForbiddenFailure(); }               // 403
class NotFoundFailure extends Failure { const NotFoundFailure(); }                 // 404
class ConflictFailure extends Failure { const ConflictFailure(); }                 // 409
class RateLimitedFailure extends Failure { const RateLimitedFailure(); }           // 429
class ValidationFailure extends Failure {                                          // 400
  const ValidationFailure(this.fieldErrors);
  final Map<String, List<String>> fieldErrors;
}
class ServerFailure extends Failure {                                              // 5xx
  const ServerFailure(this.correlationId);
  final String? correlationId;
}

// core/error/result.dart
sealed class Result<T> { const Result(); }
final class Ok<T> extends Result<T> { const Ok(this.value); final T value; }
final class Err<T> extends Result<T> { const Err(this.failure); final Failure failure; }
```

### 4.2 Roles (must match the back end names exactly)

```dart
// core/auth/role.dart
enum Role {
  student('Student'),
  ta('TA'),
  lecturer('Lecturer'),
  courseDirector('CourseDirector'),
  studentsAdmin('StudentsAdmin'),
  systemAdmin('SystemAdmin');

  const Role(this.apiName);
  final String apiName;

  static Role? fromApi(String s) =>
      Role.values.where((r) => r.apiName == s).firstOrNull; // unknown roles are ignored, never guessed
}
```

### 4.3 Entities (examples)

```dart
// features/auth/domain/entities/app_user.dart
class AppUser {
  const AppUser({required this.id, required this.fullName, required this.email,
                 required this.roles, required this.offeringRoles});
  final String id;
  final String fullName;
  final String email;
  final Set<Role> roles;                         // global role markers
  final List<OfferingRole> offeringRoles;        // course-scoped: (offeringId, role)
  bool has(Role r) => roles.contains(r);
}

class OfferingRole {
  const OfferingRole(this.offeringId, this.role);
  final String offeringId;
  final Role role;
}

// features/grades/domain/entities/grade.dart
enum GradeStatus { draft, published }
class Grade {
  const Grade({required this.id, required this.submissionId, required this.mark,
               required this.maxMark, this.feedback, required this.status,
               this.releasedAt, required this.version});
  final String id;
  final String submissionId;
  final double mark;
  final double maxMark;
  final String? feedback;
  final GradeStatus status;
  final DateTime? releasedAt;
  final String version;   // xmin from the server, sent back as If-Match on CD edits
}
```

Entities mirror the back end **response DTOs**, not the database tables. The client never sees `storage_key`, `password_hash`, `ticket_key_hash` and similar fields.

### 4.4 Repository interfaces and use cases

```dart
// features/grades/domain/repositories/grade_repository.dart
abstract interface class GradeRepository {
  Future<Result<Grade>> assign(String offeringId, String submissionId, double mark, String? feedback);
  Future<Result<Grade>> publish(String offeringId, String submissionId);
  Future<Result<Grade>> edit(String offeringId, String submissionId, double mark, String? feedback, String version);
  Future<Result<List<StudentGrade>>> myPublishedGrades();
}

// features/grades/domain/usecases/publish_grade.dart
class PublishGrade {
  const PublishGrade(this._repo);
  final GradeRepository _repo;
  Future<Result<Grade>> call(String offeringId, String submissionId) =>
      _repo.publish(offeringId, submissionId);
}
```

---

## 5. Data Layer: DTOs/Models, Data Sources, Repository Implementations

### 5.1 DTOs

```dart
// features/grades/data/models/grade_dto.dart
@freezed
abstract class GradeDto with _$GradeDto {
  const factory GradeDto({
    required String id,
    required String submissionId,
    required double mark,
    required double maxMark,
    String? feedback,
    required String status,
    DateTime? releasedAt,
    required String version,
  }) = _GradeDto;
  factory GradeDto.fromJson(Map<String, dynamic> json) => _$GradeDtoFromJson(json);
}

extension GradeDtoX on GradeDto {
  Grade toEntity() => Grade(
        id: id, submissionId: submissionId, mark: mark, maxMark: maxMark, feedback: feedback,
        status: status == 'published' ? GradeStatus.published : GradeStatus.draft,
        releasedAt: releasedAt?.toLocal(), version: version);
}
```

Run the code generator with `dart run build_runner build --delete-conflicting-outputs`. Commit the generated files or not, but be consistent (recommended: do not commit them, and run the generator in CI).

Request DTOs contain only the fields the client is allowed to set (for example `{mark, feedback}`). They never contain ids for "who did it" (`gradedBy`, `enrolledBy`), because the server derives those from the session.

### 5.2 Remote data source

```dart
// features/grades/data/datasources/grade_remote_data_source.dart
class GradeRemoteDataSource {
  GradeRemoteDataSource(this._dio);
  final Dio _dio;

  Future<GradeDto> publish(String offeringId, String submissionId) async {
    final res = await _dio.post<Map<String, dynamic>>(
        ApiPaths.publishGrade(offeringId, submissionId));
    return GradeDto.fromJson(res.data!);
  }

  Future<GradeDto> edit(String offeringId, String submissionId,
      {required double mark, String? feedback, required String version}) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      ApiPaths.grade(offeringId, submissionId),
      data: {'mark': mark, 'feedback': feedback},
      options: Options(headers: {'If-Match': version}),
    );
    return GradeDto.fromJson(res.data!);
  }
}
```

`ApiPaths` builds every path in **one** file, and every id passes through `Uri.encodeComponent`. Paths are relative (`/api/...`). There is never a hard-coded host.

### 5.3 Repository implementation

```dart
class GradeRepositoryImpl implements GradeRepository {
  GradeRepositoryImpl(this._remote);
  final GradeRemoteDataSource _remote;

  @override
  Future<Result<Grade>> publish(String offeringId, String submissionId) =>
      guard(() async => (await _remote.publish(offeringId, submissionId)).toEntity());
  // ...
}

// core/network/guard.dart - converts DioException into a Failure in ONE place
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Ok(await body());
  } on DioException catch (e) {
    return Err(mapDioException(e));
  } on FormatException {
    return const Err(ServerFailure(null));
  }
}
```

---

## 6. Presentation Layer: ViewModels, Views

### 6.1 ViewModel (Riverpod Notifier)

```dart
// features/grades/presentation/viewmodels/grade_edit_view_model.dart
@freezed
abstract class GradeEditState with _$GradeEditState {
  const factory GradeEditState({
    @Default(false) bool submitting,
    String? errorMessage,
    Map<String, List<String>>? fieldErrors,
    Grade? saved,
  }) = _GradeEditState;
}

@riverpod
class GradeEditViewModel extends _$GradeEditViewModel {
  @override
  GradeEditState build(String offeringId, String submissionId) => const GradeEditState();

  Future<void> submit({required double mark, String? feedback, required String version}) async {
    if (state.submitting) return;                     // prevent double submit
    state = state.copyWith(submitting: true, errorMessage: null, fieldErrors: null);
    final result = await ref.read(editGradeProvider)(offeringId, submissionId, mark, feedback, version);
    state = switch (result) {
      Ok(:final value) => state.copyWith(submitting: false, saved: value),
      Err(failure: ValidationFailure(:final fieldErrors)) =>
          state.copyWith(submitting: false, fieldErrors: fieldErrors),
      Err(:final failure) => state.copyWith(submitting: false, errorMessage: failure.userMessage),
    };
  }
}
```

For read screens, use `AsyncNotifier` and `AsyncValue`, and render them with a shared `AsyncValueView` widget (loading / error / data).

### 6.2 View

```dart
class GradeEditPage extends ConsumerStatefulWidget { /* ... */ }

class _GradeEditPageState extends ConsumerState<GradeEditPage> {
  final _form = GlobalKey<FormState>();
  final _mark = TextEditingController();
  final _feedback = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final vm = gradeEditViewModelProvider(widget.offeringId, widget.submissionId);
    final state = ref.watch(vm);
    ref.listen(vm.select((s) => s.saved), (_, saved) {
      if (saved != null) context.pop();
    });
    return AppScaffold(
      title: 'Edit grade',
      body: Form(
        key: _form,
        child: Column(children: [
          TextFormField(
            controller: _mark,
            decoration: InputDecoration(labelText: 'Mark (0 - ${widget.maxMark})',
                errorText: state.fieldErrors?['mark']?.first),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) => Validators.mark(v, max: widget.maxMark),
          ),
          TextFormField(controller: _feedback, maxLength: 5000, maxLines: 6,
              decoration: const InputDecoration(labelText: 'Feedback')),
          if (state.errorMessage != null) ErrorText(state.errorMessage!),
          FilledButton(
            onPressed: state.submitting ? null : () {
              if (_form.currentState!.validate()) {
                ref.read(vm.notifier).submit(
                    mark: double.parse(_mark.text), feedback: _feedback.text.trim().isEmpty ? null : _feedback.text.trim(),
                    version: widget.version);
              }
            },
            child: const Text('Save'),
          ),
        ]),
      ),
    );
  }

  @override
  void dispose() { _mark.dispose(); _feedback.dispose(); super.dispose(); }
}
```

---

## 7. State Management: Riverpod

**Choice: Riverpod (with code generation).**

Justification:
- It is DI and state management in one, so no `get_it` is needed.
- It is compile-safe and testable, because providers can be overridden in `ProviderScope` and `ProviderContainer`.
- `Notifier` / `AsyncNotifier` map directly to MVVM ViewModels, and `AsyncValue` gives loading, error and data handling for free.
- Family providers fit route parameters (`offeringId`).
- It works naturally with `go_router` redirects through a `Listenable` built from the session provider.

Rules:
- Use `ref.watch` in `build`, and `ref.read` in callbacks. Never use `ref.read` inside `build`.
- Use autoDispose by default (the generator default). Keep the session provider alive (`@Riverpod(keepAlive: true)`).
- Do not use `StateProvider` / `ChangeNotifierProvider` for new code.
- On logout, call `ref.invalidate` on all feature data, or simpler, rebuild the root `ProviderScope` with a new key, so that no previous user's data stays in memory.

---

## 8. Dependency Injection

All wiring is done in providers. Each feature has `<feature>_providers.dart`:

```dart
// core/network/api_client.dart
@Riverpod(keepAlive: true)
Dio dio(Ref ref) => buildDio(ref);

// features/grades/grades_providers.dart
@riverpod
GradeRemoteDataSource gradeRemoteDataSource(Ref ref) => GradeRemoteDataSource(ref.watch(dioProvider));

@riverpod
GradeRepository gradeRepository(Ref ref) => GradeRepositoryImpl(ref.watch(gradeRemoteDataSourceProvider));

@riverpod
PublishGrade publishGrade(Ref ref) => PublishGrade(ref.watch(gradeRepositoryProvider));

@riverpod
EditGrade editGrade(Ref ref) => EditGrade(ref.watch(gradeRepositoryProvider));
```

In tests, override the repository provider with a mock:

```dart
final container = ProviderContainer(overrides: [
  gradeRepositoryProvider.overrideWithValue(MockGradeRepository()),
]);
```

---

## 9. Routing and Role-Based Guards

### 9.1 Routes

```dart
// core/routing/routes.dart
abstract final class Routes {
  static const login = '/login';
  static const activate = '/activate';           // ?token=... (token goes to the server, is never stored)
  static const home = '/';                       // redirects to the role's landing page
  static const forbidden = '/403';
  static const guidance = '/security-guidance';
  static const account = '/account';             // password, sessions

  // Student
  static const myCourses = '/student/courses';
  static const myGrades = '/student/grades';
  // Staff (TA / Lecturer)
  static const teaching = '/staff/offerings';
  // Course Director
  static const director = '/director/offerings';
  // Students Admin
  static const enrolments = '/students-admin/offerings';
  // System Admin
  static const users = '/admin/users';
  static const incidents = '/admin/security/incidents';
  static const accessReports = '/admin/reports/access';
}
```

Offering-scoped routes (for example `/offerings/:offeringId/materials`) are shared by Student, TA and Lecturer. The page renders different actions based on `user.roleIn(offeringId)`.

### 9.2 Guard

```dart
// core/routing/role_guard.dart
const _routeRoles = <String, Set<Role>>{
  '/student': {Role.student},
  '/staff': {Role.ta, Role.lecturer},
  '/director': {Role.courseDirector},
  '/students-admin': {Role.studentsAdmin},
  '/admin': {Role.systemAdmin},
  '/offerings': {Role.student, Role.ta, Role.lecturer, Role.courseDirector},
};

String? roleRedirect(SessionState session, GoRouterState state) {
  final loc = state.matchedLocation;
  final public = loc == Routes.login || loc == Routes.activate || loc == Routes.guidance;

  return switch (session) {
    SessionUnknown() => null,                         // still loading /api/me: show splash
    SessionSignedOut() => public ? null : '${Routes.login}?from=${Uri.encodeComponent(loc)}',
    SessionSignedIn(:final user) => () {
        if (loc == Routes.login) return landingFor(user);
        for (final entry in _routeRoles.entries) {
          if (loc.startsWith(entry.key) && user.roles.intersection(entry.value).isEmpty) {
            return Routes.forbidden;
          }
        }
        return null;
      }(),
  };
}

String landingFor(AppUser u) =>
    u.has(Role.systemAdmin) ? Routes.users
  : u.has(Role.studentsAdmin) ? Routes.enrolments
  : u.has(Role.courseDirector) ? Routes.director
  : (u.has(Role.lecturer) || u.has(Role.ta)) ? Routes.teaching
  : u.has(Role.student) ? Routes.myCourses
  : Routes.forbidden;
```

```dart
// core/routing/app_router.dart
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionControllerProvider, (_, __) => refresh.value++);
  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (ctx, state) => roleRedirect(ref.read(sessionControllerProvider), state),
    routes: [/* ... */],
    errorBuilder: (_, __) => const NotFoundPage(),
  );
}
```

Rules:
- The `?from=` redirect target is validated: it must start with `/` and not `//`, and must be a known route. Never redirect to an absolute URL (open redirect).
- Guards are **UX only**. Every page must still handle a 403 or 404 from the API gracefully.
- A user with several roles (for example TA on one offering and Student on another) gets a role switcher in the navigation drawer. The landing page is chosen by the priority above.
- Use `usePathUrlStrategy()` for clean URLs. The back end `MapFallbackToFile("index.html")` serves deep links.

---

## 10. Screens per Role

Each screen shows only the actions allowed for that role by proposal Table 3.

### Common
| Screen | Route | API |
|---|---|---|
| Login | `/login` | `GET /api/auth/csrf`, `POST /api/auth/login` |
| Activate account | `/activate?token=` | `POST /api/auth/activate` |
| Account: change password, my sessions (revoke) | `/account` | `/api/me/password`, `/api/me/sessions` |
| Security guidance (phishing, password managers, no reuse) | `/security-guidance` | static |
| 403 / 404 | `/403`, fallback | - |

### Student
| Screen | Actions |
|---|---|
| My courses | List of active enrolments |
| Offering: materials, announcements, assignments | View and download materials |
| Assignment detail | Submit file (shows due date, late warning), list of own attempts |
| My submissions | Download own files |
| My grades | **Published** grades only: mark / max, feedback, released date |

### TA
| Screen | Actions |
|---|---|
| My teaching offerings | List |
| Offering: materials | Upload, soft-delete own uploads |
| Offering: assignments | Create or edit submission links |
| Assignment: submissions table | Download, enter a **draft** grade + feedback. **No publish button.** |
| Announcements | Create / delete for the offering |

### Lecturer
Everything a TA has, plus a **Publish** button per grade and a "Publish all drafts" button per assignment (with a confirm dialog that states the count).

### Course Director
| Screen | Actions |
|---|---|
| Directed offerings | List |
| Create course / create offering | Forms (code, title, credits 1-120, department, programme. Year `YYYY/YY`, term, dates) |
| Offering staff | Assign TA/Lecturer (user lookup, optional end date), end an assignment |
| Submissions + grades | View, download, **edit** grade (sends `If-Match` version, handles 409 "changed by someone else, reload"). **No publish, no materials, no upload.** |

### Students Admin
| Screen | Actions |
|---|---|
| Offerings list | Code, title, year, term only |
| Offering enrolments | Add a student (lookup), change status to withdrawn or completed. **No links to content.** |

### System Admin
| Screen | Actions |
|---|---|
| Users | Search, create account (sends an activation link), activate or deactivate, force logout |
| User roles | Assign or revoke CourseDirector / StudentsAdmin / SystemAdmin only |
| Security incidents | Date range filter, failed logins by email or IP, lockouts, access denials, upload rejections |
| Login attempts / audit log | Read-only, paginated tables with filters |
| Access reports | Per-user report + CSV download (the server generates the CSV) |

No academic content or grade values are shown anywhere in the System Admin UI.

---

## 11. API Client (dio), Cookies, CSRF, Auth Handling

```dart
// core/network/api_client.dart
Dio buildDio(Ref ref) {
  final dio = Dio(BaseOptions(
    baseUrl: '',                                   // same origin. Paths are '/api/...'
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 30),
    contentType: Headers.jsonContentType,
    responseType: ResponseType.json,
    validateStatus: (s) => s != null && s >= 200 && s < 300,
  ));
  dio.interceptors.addAll([
    CsrfInterceptor(dio),
    ErrorInterceptor(onUnauthenticated: () => ref.read(sessionControllerProvider.notifier).onExpired()),
  ]);
  return dio;
}
```

Cookies: on Flutter Web, dio uses the browser's XHR/fetch. The browser attaches the `__Host-lms_session` cookie automatically for same-origin requests. **Do not** add `cookie_jar` / `dio_cookie_manager`, and never try to read or set the session cookie. Because the request is same-origin, `withCredentials` is not required.

### 11.1 CSRF interceptor

```dart
// core/network/csrf_interceptor.dart
class CsrfInterceptor extends QueuedInterceptor {
  CsrfInterceptor(this._dio);
  final Dio _dio;
  String? _token;                                      // memory only, never persisted

  static const _unsafe = {'POST', 'PUT', 'PATCH', 'DELETE'};

  @override
  Future<void> onRequest(RequestOptions o, RequestInterceptorHandler h) async {
    if (_unsafe.contains(o.method.toUpperCase())) {
      _token ??= await _fetch();
      o.headers['X-XSRF-TOKEN'] = _token;
    }
    h.next(o);
  }

  @override
  Future<void> onError(DioException e, ErrorInterceptorHandler h) async {
    // Antiforgery failure -> refresh the token once and retry
    final isCsrf = e.response?.statusCode == 400 &&
        (e.response?.data is Map) && (e.response!.data['title'] as String?)?.contains('antiforgery') == true;
    if (isCsrf && e.requestOptions.extra['csrfRetried'] != true) {
      _token = await _fetch();
      final retry = e.requestOptions..headers['X-XSRF-TOKEN'] = _token..extra['csrfRetried'] = true;
      try { return h.resolve(await _dio.fetch(retry)); } catch (_) {}
    }
    h.next(e);
  }

  void reset() => _token = null;                       // call after login and logout (token is user-bound)

  Future<String> _fetch() async {
    final r = await _dio.get<Map<String, dynamic>>(ApiPaths.csrf);
    return r.data!['token'] as String;
  }
}
```

Coordinate the exact "antiforgery failed" signal with the back end. The recommendation is that the back end returns ProblemDetails with `type` ending in `/csrf`. Match on that, not on the title text.

### 11.2 Error interceptor and mapping

```dart
Failure mapDioException(DioException e) {
  final res = e.response;
  if (res == null) return const NetworkFailure();
  final body = res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : const {};
  return switch (res.statusCode) {
    400 => ValidationFailure(_fieldErrors(body['errors'])),
    401 => const UnauthenticatedFailure(),
    403 => const ForbiddenFailure(),
    404 => const NotFoundFailure(),
    409 => const ConflictFailure(),
    429 => const RateLimitedFailure(),
    _ => ServerFailure(body['correlationId'] as String?),
  };
}
```

On a 401 from any call except `/api/auth/login`, `ErrorInterceptor` tells `SessionController` that the session has expired. The controller clears the in-memory user, resets the CSRF token, invalidates providers and routes to `/login`.

---

## 12. Session Handling on the Web

- **Source of truth:** the server session (`user_sessions` + HttpOnly cookie). The client holds only the result of `GET /api/me` in memory (`SessionController` state).
- **App start:** the state is `SessionUnknown`. Call `/api/me`: 200 -> `SessionSignedIn(user)`, 401 -> `SessionSignedOut`.
- **Login flow:** `CsrfInterceptor.reset()` -> POST login (the interceptor fetches a token) -> on 200, `reset()` again -> GET `/api/me` -> route to the landing page.
- **Logout:** POST `/api/auth/logout` -> `reset()` CSRF -> clear state -> rebuild the `ProviderScope` -> `/login`. Do this even if the request fails (the client side must always clear).
- **Idle timeout:** the server enforces a 30-minute idle timeout (sliding) and an 8-hour absolute timeout. The client may show a warning dialog after about 25 minutes without user interaction, and sign out at 30. This is a UX convenience only. Do not "keep alive" by pinging the server on a timer.
- **Multiple tabs:** each tab calls `/api/me` on load. A logout in one tab makes the others get 401 on their next call and route to login. That is acceptable.
- **Storage:** nothing auth-related goes in `localStorage`, `sessionStorage`, IndexedDB, cookies set by Dart, or the URL. The only use of `localStorage` allowed is non-sensitive UI preferences (for example table page size), and even that is optional.
- **Activation and reset tokens** arrive in the URL query. Read the token once, send it to the API, then `context.go('/activate')` without the query so it does not stay in the history. Never log it.
- Use `Referrer-Policy` from the server, and do not link to external sites from pages that carry tokens in the URL.

```dart
sealed class SessionState { const SessionState(); }
class SessionUnknown extends SessionState { const SessionUnknown(); }
class SessionSignedOut extends SessionState { const SessionSignedOut(); }
class SessionSignedIn extends SessionState { const SessionSignedIn(this.user); final AppUser user; }

@Riverpod(keepAlive: true)
class SessionController extends _$SessionController {
  @override
  SessionState build() { Future.microtask(refresh); return const SessionUnknown(); }

  Future<void> refresh() async {
    final r = await ref.read(getCurrentUserProvider)();
    state = switch (r) { Ok(:final value) => SessionSignedIn(value), Err() => const SessionSignedOut() };
  }

  Future<void> onExpired() async {
    ref.read(csrfInterceptorProvider).reset();
    state = const SessionSignedOut();
  }
}
```

---

## 13. Input Validation

Client-side validation is **for usability only**. The server re-validates everything (proposal 6.2). Mirror the back end limits so users get early feedback:

```dart
// core/validation/validators.dart
abstract final class Validators {
  static String? required(String? v, [String label = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  static String? email(String? v) {
    if (required(v, 'Email') case final e?) return e;
    if (v!.length > 256) return 'Email is too long';
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v) ? null : 'Enter a valid email';
  }

  static String? newPassword(String? v) {
    if (v == null || v.length < 12) return 'At least 12 characters';
    if (!RegExp(r'[A-Z]').hasMatch(v)) return 'Add an uppercase letter';
    if (!RegExp(r'[a-z]').hasMatch(v)) return 'Add a lowercase letter';
    if (!RegExp(r'\d').hasMatch(v)) return 'Add a digit';
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(v)) return 'Add a symbol';
    return null;
  }

  static String? mark(String? v, {required double max}) {
    final d = double.tryParse(v ?? '');
    if (d == null) return 'Enter a number';
    if (d < 0 || d > max) return 'Must be between 0 and $max';
    if (((d * 100).round() / 100) != d) return 'At most 2 decimal places';
    return null;
  }

  static String? courseCode(String? v) =>
      RegExp(r'^[A-Z0-9]{2,20}$').hasMatch(v ?? '') ? null : '2-20 uppercase letters or digits';
  static String? credits(String? v) {
    final n = int.tryParse(v ?? '');
    return (n == null || n < 1 || n > 120) ? 'Between 1 and 120' : null;
  }
  static String? academicYear(String? v) =>
      RegExp(r'^\d{4}/\d{2}$').hasMatch(v ?? '') ? null : 'Format YYYY/YY';
  static String? maxLen(String? v, int n) => (v != null && v.length > n) ? 'Max $n characters' : null;
}
```

- Set `maxLength` on `TextFormField`s to match the DB lengths (title 200, full_name 200, and so on).
- Trim input before sending. Do not "sanitize" HTML on the client. The server stores the text, and Flutter renders it as plain `Text`.
- Show server `ValidationFailure.fieldErrors` under the matching fields.
- Login password field: `obscureText: true`, `autocorrect: false`, `enableSuggestions: false`, and `autofillHints: [AutofillHints.password]` (allow password managers, as the guidance page recommends).

---

## 14. Error Handling

`failure_messages.dart` maps each `Failure` to a user message. **Never** show raw server text, exception `toString()` or stack traces.

| Failure | Message |
|---|---|
| NetworkFailure | "Cannot reach the server. Check your connection and try again." |
| Unauthenticated | (redirect to login) "Your session has ended. Please sign in again." |
| Forbidden | "You do not have permission to do this." |
| NotFound | "This item was not found or you do not have access to it." |
| Conflict | "This record was changed by someone else. Reload and try again." |
| RateLimited | "Too many attempts. Please wait a minute and try again." |
| Validation | field-level messages, otherwise "Please check the highlighted fields." |
| ServerFailure | "Something went wrong. Reference: {correlationId}" |

- Login failure always shows "Invalid email or password." (the server is generic too).
- Global handlers in `main.dart`: set `FlutterError.onError` and `PlatformDispatcher.instance.onError` to show a generic error and `debugPrint` **only in debug mode** (`kDebugMode`). Do not send errors to third-party services.
- Set `ErrorWidget.builder` in release to a plain "Something went wrong" box.
- Never use `print`. Use `debugPrint` guarded by `kDebugMode`, and never print user data, tokens or responses.

---

## 15. No Secrets Client-Side

Everything in a Flutter Web build is public: it ships as JavaScript/WASM, and anyone can read it.
- No API keys, DB info, admin passwords, signing keys or "hidden" admin URLs in Dart code, `--dart-define`, `.env` assets or `web/index.html`.
- `AppConfig` holds only non-secret values (app name, upload size limit and allowed extensions **for UX**, idle warning minutes).
- No feature flags that unlock privileged behaviour client-side. The server decides.
- Do not add `flutter_dotenv` or bundle `.env` as an asset.
- Never embed test credentials. Seed users exist only in the back end dev seeder.

---

## 16. CSP, XSS and Flutter Web Build Settings

The back end sends this CSP (BACKEND_GUIDELINES 15.2):

```
default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline';
img-src 'self' data: blob:; font-src 'self'; connect-src 'self'; object-src 'none';
base-uri 'self'; frame-ancestors 'none'; form-action 'self'
```

Make the build compatible with it:
- Build with `flutter build web --release --csp --no-web-resources-cdn`. `--csp` avoids `eval`-style code paths. `--no-web-resources-cdn` bundles CanvasKit locally instead of loading it from gstatic, so `script-src 'self'` works. If a WASM build is used (`--wasm`), `'wasm-unsafe-eval'` is already allowed.
- **Fonts:** bundle the fonts as assets (`pubspec.yaml` `fonts:`). Do not use `google_fonts` runtime fetching (it would need `fonts.gstatic.com`). Set `GoogleFonts.config.allowRuntimeFetching = false` if the package is present at all.
- `web/index.html`: keep only the default `flutter_bootstrap.js` script tag. **No inline `<script>` blocks.** Move any config into `flutter_bootstrap.js` customisation or Dart. Do not add a `<meta http-equiv="Content-Security-Policy">` that conflicts with the header (the header is authoritative).
- Test the release build served by Kestrel with the CSP header on, and check the browser console for CSP violations before every milestone demo.

XSS:
- Flutter renders text to canvas or DOM text nodes, so `Text(userString)` is safe. **Never** use `HtmlElementView` with user-provided HTML, `dart:html`/`package:web` `innerHTML` / `setInnerHtml`, or Markdown/HTML renderers on announcement or message bodies. If rich text is needed later, use a Markdown renderer with HTML disabled and links filtered to `https:`.
- Links in user content: do not auto-link. If you open a URL, allow only `https:` schemes and use `url_launcher` with `webOnlyWindowName: '_blank'`. The browser adds `noopener` for `_blank` from `window.open` with the `noopener` feature, so set it explicitly.
- Never build URLs by string concatenation from user input. Use `Uri` and `encodeComponent`.
- Clickjacking is handled by `frame-ancestors 'none'` + `X-Frame-Options: DENY` on the server. Do not add iframe embedding.

---

## 17. File Upload and Download

### 17.1 Upload

```dart
Future<Result<Submission>> submit(String offeringId, String assignmentId, PlatformFile f) async {
  if (f.bytes == null) return const Err(ValidationFailure({'file': ['Could not read file']}));
  if (f.size > AppConfig.maxUploadBytes) {
    return const Err(ValidationFailure({'file': ['File is too large']}));
  }
  final ext = p.extension(f.name).toLowerCase();
  if (!AppConfig.allowedExtensions.contains(ext)) {
    return const Err(ValidationFailure({'file': ['File type not allowed']}));
  }
  final form = FormData.fromMap({
    'file': MultipartFile.fromBytes(f.bytes!, filename: f.name), // the server ignores the name for storage
  });
  return guard(() async => (await _remote.submit(offeringId, assignmentId, form,
      onSendProgress: _progress)).toEntity());
}
```

- Pick with `FilePicker.platform.pickFiles(withData: true, allowMultiple: false, type: FileType.custom, allowedExtensions: [...])`.
- These client checks are UX only. The server checks magic bytes, size and the allow-list (BACKEND 12).
- Show a progress indicator, and disable the submit button while uploading. Show the server rejection message mapped from `ValidationFailure`.
- Show "This submission will be marked late" when `now > dueAt`, but **the server decides** `is_late`.
- After success, show the server-returned SHA-256 (shortened) and the time as a receipt.

### 17.2 Download

Downloads go through authorized API endpoints. The browser sends the cookie, and the server returns `Content-Disposition: attachment`.

```dart
// core/utils/file_download.dart
import 'package:web/web.dart' as web;

void downloadViaBrowser(String apiPath) {
  // GET needs no CSRF token. A same-origin navigation sends the session cookie.
  final a = web.HTMLAnchorElement()
    ..href = apiPath           // relative '/api/...'
    ..download = ''
    ..rel = 'noopener';
  a.click();
}
```

- Never render uploaded files inline (no `Image.network` for submissions, no PDF viewers that execute content). Always download them.
- Display `originalFilename` with `Text` only.

---

## 18. Accessibility Basics

- Use Material widgets with labels: every `TextFormField` has `labelText`, and every `IconButton` has a `tooltip` (used as the semantics label).
- Call `SemanticsBinding.instance.ensureSemantics()` in `main()` so screen readers and automated tests can see the semantics tree on the web.
- Make sure there is a keyboard path for everything: logical focus order (`FocusTraversalGroup`), Enter submits forms, and dialogs trap focus and close with Esc.
- Minimum tap target 48x48. Text scale works up to 200% without clipping (avoid fixed heights).
- Keep text at WCAG AA contrast (4.5:1) and non-text parts such as input borders and focus rings at 3:1. The Registry palette is checked by `test/core/ui/palette_contrast_test.dart` (the table is in FD15), so a changed colour must keep that test green. Never use colour alone for status (for example add the words "Published" / "Draft" next to colour chips).
- Keyboard focus is always visible: buttons draw the gap ring (a 2 px petrol ring, 2 px outside), text fields a 2 px petrol border, drawer tiles an inset ring. Do not switch focus colours or overlays off.
- Motion respects reduced motion: durations come from `AppMotion.of(context)`, which is zero when `MediaQuery.disableAnimations` is true (`ReducedMotionScope` sets it from the browser setting).
- Mark errors with text, not only red borders. Announce async results with `SemanticsService.announce` for important actions (submit, publish).
- Tables: use `DataTable` with header labels. Provide a list fallback on narrow screens.
- Set the page title per route (`Title` widget or `SystemChrome.setApplicationSwitcherDescription`).

---

## 19. Theming

The theme lives in `core/ui/app_theme.dart` (FD9, FD14, FD15). `buildTheme` outline:

```dart
// core/ui/app_theme.dart
ThemeData buildTheme(Brightness b) {
  final scheme = b == Brightness.light
      ? registryLightScheme                     // explicit ColorScheme from RegistryPalette
      : ColorScheme.fromSeed(seedColor: RegistryPalette.petrol, brightness: b); // unused fallback
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: appFontFamily,                  // 'AtkinsonHyperlegibleNext', bundled
    textTheme: registryTextTheme,               // fixed scale, sizes 11 to 32
    extensions: const [RegistryColors.standard],// status tones, hover tint, rule, mono and secret styles
    visualDensity: VisualDensity.standard,
  ).copyWith(/* app bar, card, input, data table, tabs, buttons with GapRingBorder,
                navigation rail, drawer, menus, dialog, snackbar, tooltip, scrollbar,
                progress indicator, text selection */);
}
```

- Use the custom Registry palette (`RegistryPalette`), never a raw hex colour in a page. Read the extra tokens with `Theme.of(context).registry`. Every text and non-text pair is covered by the contrast test.
- Light mode only (`ThemeMode.light`, see FD14).
- Motion only shows a change of state, and it comes from `AppMotion` (120, 180 and 240 ms). It is zero under reduced motion. No loops except the progress indicator, no `AnimatedSwitcher` for loading (fade only the incoming child with `FadeIn`), page changes stay instant.
- No illustrations, splash art or decorative images. The registry rule is the one signature and is used only under the app bar and at the head of the sign-in panel.
- Use a responsive layout via one `AppScaffold`: `NavigationRail` at width >= 840, and a `Drawer` below that. Content width is capped at 1200.
- Use shared widgets only from `core/ui/widgets`. Style only in `core/ui` (the theme and the shared widgets): do not style pages one by one.
- Fonts are bundled (FD9). Code and secrets use `monoFontFamily` through the `mono` and `secret` styles of `RegistryColors`, never `'monospace'`.

---

## 20. Testing

| Level | What | Tools |
|---|---|---|
| Unit (domain) | Use cases call the repository correctly, `Validators` | `test`, `mocktail` |
| Unit (data) | DTO `fromJson`/`toEntity`, `mapDioException` for each status, `CsrfInterceptor` adds the header only on unsafe methods and retries once | `http_mock_adapter` |
| ViewModel | State transitions: submitting -> saved / fieldErrors / errorMessage. No double submit. | `ProviderContainer` + overrides |
| Widget | Role-gated buttons: TA grade page has **no** Publish button, Lecturer does. CD edit page has no materials link. Admin pages show no grade values. | `flutter_test`, `pumpWidget` with `ProviderScope(overrides:)` |
| Routing | `roleRedirect` table test: every role x every route prefix -> allowed / `/403` / `/login`. The `?from=` open-redirect is rejected. | pure Dart test |
| Integration | Login -> landing -> logout against the real back end (dev compose), with CSP on | `integration_test` + `flutter drive -d web-server` / Chrome |

Example routing test:

```dart
test('TA cannot open admin routes', () {
  final s = SessionSignedIn(fakeUser(roles: {Role.ta}));
  expect(roleRedirect(s, fakeState('/admin/users')), Routes.forbidden);
  expect(roleRedirect(s, fakeState('/staff/offerings')), isNull);
});
```

Commands: `flutter analyze`, `flutter test`, `dart format --set-exit-if-changed .`, `dart run build_runner build -d`.

---

## 21. Conventions

- Files `snake_case.dart`. Classes `PascalCase`. Providers are `xxxProvider` (generated).
- One widget class per file for pages. Small private widgets may live in the same file.
- Suffixes: `*Page` (route widget), `*ViewModel`, `*State`, `*Dto`, `*RemoteDataSource`, `*Repository` / `*RepositoryImpl`, and use case classes named as verbs (`PublishGrade`).
- Use `const` constructors wherever possible. Use `final` fields only.
- No business logic in widgets. No `BuildContext` in ViewModels.
- Dates: parse as UTC from the API and display with `toLocal()` via `core/utils/date_format.dart`.
- Strings: keep user-facing text in one place per feature (`<feature>_strings.dart`), ready for later l10n.
- `analysis_options.yaml`:

```yaml
include: package:flutter_lints/flutter.yaml
analyzer:
  errors:
    invalid_annotation_target: ignore
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
linter:
  rules:
    - avoid_print
    - prefer_const_constructors
    - prefer_final_locals
    - always_declare_return_types
    - unawaited_futures
    - avoid_dynamic_calls
    - use_build_context_synchronously
```

- Local development on the Mac:
  - Option A (recommended for security testing): `flutter build web --csp --no-web-resources-cdn`, copy `build/web` into the API's `wwwroot`, and run the API with `dotnet run` at `https://localhost:5001`. Same origin, real cookies, real CSRF.
  - Option B (fast UI iteration): `flutter run -d chrome --web-port 5173` with a dev-only proxy. Run the API in Development and have it **serve the Flutter dev server through a dev-only YARP/SPA proxy**, or simply use option A with `--watch`. Do **not** enable CORS on the API to make option B work.

---

## 22. Rules for Claude Code (Checklist)

### Do
- [ ] Follow the feature-first `data/domain/presentation` structure. Put DI in `<feature>_providers.dart`.
- [ ] Use relative `/api/...` paths from `ApiPaths`. Keep one `Dio` instance from `dioProvider`.
- [ ] Rely on the browser to send the HttpOnly session cookie. Keep the user profile and CSRF token in memory only.
- [ ] Send `X-XSRF-TOKEN` on every POST/PUT/PATCH/DELETE through `CsrfInterceptor`. Reset it after login and logout.
- [ ] Map every `DioException` to a `Failure` in `guard()`. Show messages from `failure_messages.dart`.
- [ ] Add a role guard entry for every new route prefix, and a routing test for it.
- [ ] Hide actions that a role cannot perform (per proposal Table 3), and still handle 403/404 from the server.
- [ ] Mirror server validation limits in form validators and `maxLength`.
- [ ] Render all user-generated text with `Text`/`SelectableText` only.
- [ ] Build releases with `--csp --no-web-resources-cdn`, using bundled fonts.
- [ ] Write ViewModel and widget tests for every role-gated screen.
- [ ] Keep the UI minimal and accessible (labels, tooltips, keyboard, contrast).

### Don't
- [ ] Don't store tokens, cookies, user data or passwords in localStorage, sessionStorage, IndexedDB, `shared_preferences`, `flutter_secure_storage` or URLs.
- [ ] Don't add JWT handling, `Authorization: Bearer` headers, cookie jars or refresh-token logic. The session is a server cookie.
- [ ] Don't hard-code hosts, ports or `http://` URLs. Don't ask the back end to enable CORS.
- [ ] Don't put any secret, API key or credential in Dart code, `--dart-define`, assets or `index.html`.
- [ ] Don't render HTML from user content (`HtmlElementView`, `innerHTML`, HTML/Markdown-with-HTML widgets).
- [ ] Don't load scripts, fonts or CanvasKit from CDNs. Don't add inline scripts to `index.html`.
- [ ] Don't show a Publish button to TAs or Course Directors. Don't show content, submission or grade data to Students Admin or System Admin.
- [ ] Don't treat client-side role checks or validation as security controls.
- [ ] Don't display raw server error text, exception strings or stack traces. Don't `print`.
- [ ] Don't add analytics, crash reporting SDKs or other third-party network calls.
- [ ] Don't add decorative UI (animations, gradients, illustrations) or new packages without a stated reason.
- [ ] Don't send `gradedBy`, `enrolledBy`, `assignedBy`, `status` or other server-owned fields in requests.
