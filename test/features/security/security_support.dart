import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/network/paged.dart';
import 'package:frontend/core/ui/app_theme.dart';
import 'package:frontend/features/courses/courses_providers.dart';
import 'package:frontend/features/security/domain/entities/access_report.dart';
import 'package:frontend/features/security/domain/entities/audit_entry.dart';
import 'package:frontend/features/security/domain/entities/incident.dart';
import 'package:frontend/features/security/domain/entities/login_attempt.dart';
import 'package:frontend/features/security/domain/entities/report_queries.dart';
import 'package:frontend/features/security/domain/repositories/security_repository.dart';
import 'package:frontend/features/security/security_providers.dart';
import 'package:frontend/features/security/security_routes.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/support.dart';
import '../../support/fakes.dart';
import '../../support/harness.dart';
import '../student_support.dart' show slice;

const String uuidA = '123e4567-e89b-12d3-a456-426614174000';
const String uuidB = '9b2d7f1e-4c3a-4e8b-8f6d-0a1b2c3d4e5f';

// ---------------------------------------------------------------- builders

Incident incident({
  IncidentType? type = IncidentType.failedLoginBurstIp,
  String? email = 'victim@example.com',
  String? ip = '10.0.0.7',
  int? count = 12,
  String? detail = 'POST /api/auth/login 401',
  String? correlationId = 'corr-1',
  DateTime? at,
}) => Incident(
  occurredAt: at ?? DateTime.utc(2026, 11, 20, 9, 30),
  type: type,
  email: email,
  ipAddress: ip,
  count: count,
  detail: detail,
  correlationId: correlationId,
);

LoginAttempt loginAttempt(
  int id, {
  bool succeeded = false,
  String email = 'who@example.com',
  String? reason = 'bad_password',
}) => LoginAttempt(
  id: id,
  attemptedAt: DateTime.utc(2026, 11, 20, 8, id % 60),
  email: email,
  userId: succeeded ? uuidA : null,
  ipAddress: '10.0.0.$id',
  succeeded: succeeded,
  failureReason: succeeded ? null : reason,
);

AuditEntry auditEntry(
  int id, {
  String action = 'user.update',
  Object? oldValues,
  Object? newValues,
  String? userEmail = 'admin@example.com',
}) => AuditEntry(
  id: id,
  occurredAt: DateTime.utc(2026, 11, 20, 7, id % 60),
  action: action,
  userEmail: userEmail,
  entityType: 'User',
  entityId: 'entity-$id',
  ipAddress: '10.1.1.$id',
  correlationId: 'corr-$id',
  oldValues: oldValues,
  newValues: newValues,
);

AccessUserReport accessUser({
  String id = uuidA,
  String email = 'carol@example.com',
  String name = 'Carol Ng',
  int actions = 3,
  int denied = 2,
  List<AccessRole>? roles,
}) => AccessUserReport(
  userId: id,
  email: email,
  fullName: name,
  isActive: true,
  roles:
      roles ??
      [
        AccessRole(
          role: 'Lecturer',
          scope: 'course',
          offeringId: 'o1',
          courseCode: 'CS101',
          academicYear: '2026/27',
          term: 'Autumn',
          validFrom: DateTime.utc(2026, 9, 1),
          validUntil: DateTime.utc(2027, 1, 31),
          isCurrent: true,
          assignedByEmail: 'boss@example.com',
        ),
        AccessRole(
          role: 'Wizard',
          scope: 'global',
          validFrom: DateTime.utc(2026, 9, 1),
          isCurrent: false,
        ),
      ],
  sessionsTotal: 2,
  sessions: [
    AccessSession(
      createdAt: DateTime.utc(2026, 11, 1, 8),
      lastSeenAt: DateTime.utc(2026, 11, 1, 9),
      ipAddress: '10.0.0.1',
    ),
  ],
  loginsSucceeded: 4,
  loginsFailed: 1,
  logins: [
    AccessLoginAttempt(
      attemptedAt: DateTime.utc(2026, 11, 2, 8),
      succeeded: false,
      ipAddress: '10.0.0.2',
      failureReason: 'bad_password',
    ),
  ],
  actionsTotal: actions,
  actions: [
    AccessAction(
      occurredAt: DateTime.utc(2026, 11, 3, 8),
      action: 'grade.publish',
      entityType: 'Grade',
      entityId: 'g-1',
    ),
  ],
  accessDeniedCount: denied,
);

// -------------------------------------------------------------------- fake

class Call<Q> {
  Call(this.query, this.page, this.pageSize);

  final Q query;
  final int page;
  final int pageSize;
}

/// The security repository over lists in memory. It records every request.
class FakeSecurityRepository implements SecurityRepository {
  List<Incident> incidentRows = [];
  List<LoginAttempt> loginRows = [];
  List<AuditEntry> auditRows = [];
  List<AccessUserReport> accessRows = [];

  final List<Call<IncidentQuery>> incidentCalls = [];
  final List<Call<LoginAttemptQuery>> loginCalls = [];
  final List<Call<AuditQuery>> auditCalls = [];
  final List<Call<AccessQuery>> accessCalls = [];

  Failure? incidentFailure;
  Failure? loginFailure;
  Failure? auditFailure;
  Failure? accessFailure;

  /// Pretends the list is this long (for the 10 000 row limit).
  int? forcedTotalCount;

  Result<Paged<T>> _answer<T>(List<T> all, int page, int size, Failure? f) {
    if (f != null) return Err(f);
    final s = slice(all, page, size);
    final total = forcedTotalCount;
    if (total == null) return Ok(s);
    return Ok(
      Paged<T>(
        items: s.items,
        page: page,
        pageSize: size,
        totalCount: total,
        totalPages: (total + size - 1) ~/ size,
      ),
    );
  }

  @override
  Future<Result<Paged<Incident>>> incidents(
    IncidentQuery query, {
    required int page,
    required int pageSize,
  }) async {
    incidentCalls.add(Call(query, page, pageSize));
    return _answer(incidentRows, page, pageSize, incidentFailure);
  }

  @override
  Future<Result<Paged<LoginAttempt>>> loginAttempts(
    LoginAttemptQuery query, {
    required int page,
    required int pageSize,
  }) async {
    loginCalls.add(Call(query, page, pageSize));
    return _answer(loginRows, page, pageSize, loginFailure);
  }

  @override
  Future<Result<Paged<AuditEntry>>> auditLogs(
    AuditQuery query, {
    required int page,
    required int pageSize,
  }) async {
    auditCalls.add(Call(query, page, pageSize));
    return _answer(auditRows, page, pageSize, auditFailure);
  }

  @override
  Future<Result<Paged<AccessUserReport>>> accessReport(
    AccessQuery query, {
    required int page,
    required int pageSize,
  }) async {
    accessCalls.add(Call(query, page, pageSize));
    return _answer(accessRows, page, pageSize, accessFailure);
  }
}

/// A container with the fake repository, for view-model tests.
ProviderContainer securityContainer(FakeSecurityRepository repo) {
  final c = ProviderContainer(
    retry: (count, error) => null,
    overrides: [securityRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(c.dispose);
  return c;
}

// --------------------------------------------------------------------- app

/// The security routes over a fake repository. Downloads are recorded in
/// [downloads] instead of going to the browser.
class SecurityApp {
  SecurityApp({FakeSecurityRepository? repo})
    : repo = repo ?? FakeSecurityRepository();

  final FakeSecurityRepository repo;
  final List<String> downloads = [];

  List<Override> get overrides => [
    sessionControllerProvider.overrideWith(
      () => FakeSessionController(
        SessionSignedIn(
          makeUser(
            id: 'me',
            fullName: 'Sam Sysadmin',
            global: const {Role.systemAdmin},
          ),
        ),
      ),
    ),
    securityRepositoryProvider.overrideWithValue(repo),
    fileDownloaderProvider.overrideWithValue(downloads.add),
  ];

  late GoRouter router;

  Future<void> pump(
    WidgetTester tester,
    String location, {
    double width = 1200,
    double height = 900,
    List<RouteBase> extraRoutes = const [],
    List<Override> extra = const [],
  }) async {
    setWindow(tester, width, height);
    await tester.pumpWidget(const SizedBox.shrink());
    router = GoRouter(
      initialLocation: location,
      routes: [...securityRoutes, ...extraRoutes],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...overrides, ...extra],
        child: MaterialApp.router(
          theme: buildTheme(Brightness.light),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String get location => router.routeInformationProvider.value.uri.toString();

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
}
