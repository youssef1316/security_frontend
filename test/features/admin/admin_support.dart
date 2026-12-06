import 'dart:async';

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
import 'package:frontend/features/admin/admin_providers.dart';
import 'package:frontend/features/admin/admin_routes.dart';
import 'package:frontend/features/admin/domain/entities/admin_user.dart';
import 'package:frontend/features/admin/domain/entities/issued_password.dart';
import 'package:frontend/features/admin/domain/entities/new_account_input.dart';
import 'package:frontend/features/admin/domain/entities/user_patch.dart';
import 'package:frontend/features/admin/domain/repositories/admin_repository.dart';
import 'package:frontend/features/announcements/announcements_providers.dart';
import 'package:frontend/features/announcements/announcements_routes.dart';
import 'package:frontend/features/announcements/domain/entities/announcement.dart';
import 'package:frontend/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:frontend/features/announcements/domain/repositories/global_announcement_admin_repository.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:frontend/features/director/domain/entities/department.dart';
import 'package:frontend/features/director/presentation/viewmodels/departments_view_model.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/support.dart';
import '../../support/fakes.dart';
import '../../support/harness.dart';
import '../student_support.dart' show slice;

/// The temporary password every fake hands out. Tests search for it.
const String secretPassword = 'Tmp-Secret-9f3kQ2xL';

// ---------------------------------------------------------------- builders

UserRole globalRole(Role role) => UserRole(role: role, global: true);

AdminUser adminUser(
  String id, {
  String email = 'alice@example.com',
  String name = 'Alice Adams',
  String? universityId = 'U1001',
  String? departmentId,
  bool isActive = true,
  bool mustChange = false,
  bool locked = false,
  List<UserRole> roles = const [],
}) => AdminUser(
  id: id,
  email: email,
  fullName: name,
  universityId: universityId,
  departmentId: departmentId,
  isActive: isActive,
  mustChangePassword: mustChange,
  isLockedOut: locked,
  createdAt: DateTime.utc(2026, 9, 1, 8),
  roles: roles,
);

Announcement announcement(
  String id, {
  String title = 'Welcome',
  String body = 'Term starts soon.',
}) => Announcement(
  id: id,
  title: title,
  body: body,
  authorName: 'Admin',
  publishedAt: DateTime.utc(2026, 9, 2, 9),
);

const List<Department> testDepartments = [
  Department(id: 'd1', code: 'CS', name: 'Computer Science'),
  Department(id: 'd2', code: 'EE', name: 'Electrical <b>Eng</b>'),
];

// -------------------------------------------------------------------- fake

class UserListCall {
  UserListCall(this.query, this.page, this.pageSize);

  final String? query;
  final int? page;
  final int? pageSize;
}

/// The admin repository over a list in memory. It records what was asked for.
class FakeAdminRepository implements AdminRepository {
  FakeAdminRepository({List<AdminUser>? users}) : users = users ?? [];

  List<AdminUser> users;

  final List<UserListCall> listCalls = [];
  final List<NewAccountInput> created = [];
  final List<(String, UserPatch)> updates = [];
  final List<(String, Role)> assigned = [];

  /// The `departmentId` of each assign call, in the same order as [assigned].
  final List<String?> assignedDepartments = [];
  final List<(String, Role)> revoked = [];
  final List<String> deleted = [];
  final List<String> resets = [];
  final List<String> logouts = [];

  Failure? listFailure;
  Failure? createFailure;
  Failure? updateFailure;
  Failure? assignFailure;
  Failure? revokeFailure;
  Failure? deleteFailure;
  Failure? resetFailure;
  Failure? logoutFailure;
  int revokedCount = 2;

  /// When set, every write waits for it first.
  Future<void>? gate;

  @override
  Future<Result<Paged<AdminUser>>> listUsers({
    String? query,
    int? page,
    int? pageSize,
  }) async {
    listCalls.add(UserListCall(query, page, pageSize));
    final f = listFailure;
    if (f != null) return Err(f);
    final q = (query ?? '').toLowerCase();
    return Ok(
      slice(
        [
          for (final u in users)
            if (q.isEmpty ||
                u.email.toLowerCase().contains(q) ||
                u.fullName.toLowerCase().contains(q) ||
                (u.universityId ?? '').toLowerCase().contains(q))
              u,
        ],
        page,
        pageSize,
      ),
    );
  }

  @override
  Future<Result<CreatedAccount>> createUser(NewAccountInput input) async {
    created.add(input);
    await gate;
    final f = createFailure;
    if (f != null) return Err(f);
    final user = adminUser(
      'new-${created.length}',
      email: input.email,
      name: input.fullName,
      universityId: input.universityId,
      departmentId: input.departmentId,
      mustChange: true,
    );
    users = [user, ...users];
    return Ok(
      CreatedAccount(
        user: user,
        password: IssuedPassword(
          value: secretPassword,
          expiresAt: DateTime.utc(2026, 9, 5, 8),
        ),
      ),
    );
  }

  void _replace(String id, AdminUser Function(AdminUser u) change) {
    users = [
      for (final u in users)
        if (u.id == id) change(u) else u,
    ];
  }

  @override
  Future<Result<void>> updateUser(String userId, UserPatch patch) async {
    updates.add((userId, patch));
    await gate;
    final f = updateFailure;
    if (f != null) return Err<void>(f);
    _replace(
      userId,
      (u) => adminUser(
        u.id,
        email: u.email,
        name: patch.fullName ?? u.fullName,
        universityId: patch.universityId ?? u.universityId,
        departmentId: patch.departmentId ?? u.departmentId,
        isActive: patch.isActive ?? u.isActive,
        mustChange: u.mustChangePassword,
        locked: u.isLockedOut,
        roles: u.roles,
      ),
    );
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> assignRole(
    String userId,
    Role role, {
    String? departmentId,
  }) async {
    assigned.add((userId, role));
    assignedDepartments.add(departmentId);
    await gate;
    final f = assignFailure;
    if (f != null) return Err<void>(f);
    _replace(
      userId,
      (u) => adminUser(
        u.id,
        email: u.email,
        name: u.fullName,
        universityId: u.universityId,
        departmentId: role == Role.courseDirector
            ? departmentId
            : u.departmentId,
        isActive: u.isActive,
        roles: [...u.roles, globalRole(role)],
      ),
    );
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> revokeRole(String userId, Role role) async {
    revoked.add((userId, role));
    await gate;
    final f = revokeFailure;
    if (f != null) return Err<void>(f);
    _replace(
      userId,
      (u) => adminUser(
        u.id,
        email: u.email,
        name: u.fullName,
        universityId: u.universityId,
        isActive: u.isActive,
        roles: [
          for (final r in u.roles)
            if (!(r.global && r.role == role)) r,
        ],
      ),
    );
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> deleteUser(String userId) async {
    deleted.add(userId);
    await gate;
    final f = deleteFailure;
    if (f != null) return Err<void>(f);
    users = [
      for (final u in users)
        if (u.id != userId) u,
    ];
    return const Ok<void>(null);
  }

  @override
  Future<Result<IssuedPassword>> resetTemporaryPassword(String userId) async {
    resets.add(userId);
    await gate;
    final f = resetFailure;
    if (f != null) return Err(f);
    return Ok(
      IssuedPassword(
        value: secretPassword,
        expiresAt: DateTime.utc(2026, 9, 5, 8),
      ),
    );
  }

  @override
  Future<Result<int>> revokeSessions(String userId) async {
    logouts.add(userId);
    await gate;
    final f = logoutFailure;
    if (f != null) return Err(f);
    return Ok(revokedCount);
  }
}

/// Global announcements in memory: read and write.
class FakeGlobalAnnouncements
    implements AnnouncementRepository, GlobalAnnouncementAdminRepository {
  FakeGlobalAnnouncements([List<Announcement>? items]) : items = items ?? [];

  List<Announcement> items;
  final List<(String, String)> posted = [];
  final List<String> deleted = [];
  Failure? createFailure;
  Failure? deleteFailure;
  Completer<void>? gate;

  @override
  Future<Result<Paged<Announcement>>> listGlobal({
    int? page,
    int? pageSize,
  }) async => Ok(slice(items, page, pageSize));

  @override
  Future<Result<Announcement>> create({
    required String title,
    required String body,
  }) async {
    posted.add((title, body));
    await gate?.future;
    final f = createFailure;
    if (f != null) return Err(f);
    final a = announcement('a-${posted.length}', title: title, body: body);
    items = [a, ...items];
    return Ok(a);
  }

  @override
  Future<Result<void>> delete(String announcementId) async {
    deleted.add(announcementId);
    final f = deleteFailure;
    if (f != null) return Err<void>(f);
    items = [
      for (final a in items)
        if (a.id != announcementId) a,
    ];
    return const Ok<void>(null);
  }
}

// --------------------------------------------------------------------- app

/// The admin routes over fake repositories.
class AdminApp {
  AdminApp({
    FakeAdminRepository? repo,
    FakeGlobalAnnouncements? announcements,
    this.user,
    this.sessionController,
  }) : repo = repo ?? FakeAdminRepository(),
       announcements = announcements ?? FakeGlobalAnnouncements();

  final FakeAdminRepository repo;
  final FakeGlobalAnnouncements announcements;
  final AppUser? user;
  final FakeSessionController? sessionController;

  /// The session controller of the newest scope (a new one is built for
  /// each `pump`).
  late FakeSessionController session;

  FakeSessionController _newSession() => session =
      sessionController ??
      FakeSessionController(
        SessionSignedIn(
          user ??
              makeUser(
                id: 'me',
                fullName: 'Sam Sysadmin',
                global: const {Role.systemAdmin},
              ),
        ),
      );

  List<Override> get overrides => [
    sessionControllerProvider.overrideWith(_newSession),
    adminRepositoryProvider.overrideWithValue(repo),
    announcementRepositoryProvider.overrideWithValue(announcements),
    globalAnnouncementAdminRepositoryProvider.overrideWithValue(announcements),
    departmentsProvider.overrideWith((ref) async => testDepartments),
  ];

  late GoRouter router;

  Future<void> pump(
    WidgetTester tester,
    String location, {
    double width = 1200,
    double height = 900,
    List<Override> extra = const [],
  }) async {
    setWindow(tester, width, height);
    await tester.pumpWidget(const SizedBox.shrink());
    router = GoRouter(
      initialLocation: location,
      routes: [...adminRoutes, ...announcementsRoutes],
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

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The dialog's button (not a button of the page under it).
Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(FilledButton, label),
);

/// Every text a screen reader or an eye can find in the tree: `Text`,
/// tooltips and semantics labels.
List<String> allTexts(WidgetTester tester) {
  final texts = <String>[];
  for (final w in tester.widgetList<Text>(find.byType(Text))) {
    texts.add(w.data ?? w.textSpan?.toPlainText() ?? '');
  }
  for (final w in tester.widgetList<EditableText>(find.byType(EditableText))) {
    texts.add(w.controller.text);
  }
  for (final w in tester.widgetList<Tooltip>(find.byType(Tooltip))) {
    texts.add(w.message ?? '');
  }
  for (final w in tester.widgetList<Semantics>(find.byType(Semantics))) {
    for (final s in [
      w.properties.label,
      w.properties.tooltip,
      w.properties.hint,
    ]) {
      if (s != null) texts.add(s);
    }
  }
  for (final w in tester.widgetList<Icon>(find.byType(Icon))) {
    if (w.semanticLabel != null) texts.add(w.semanticLabel!);
  }
  return texts;
}

/// Types into the text field with this label.
Future<void> enter(WidgetTester tester, String label, String text) async {
  final field = find.widgetWithText(TextField, label);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}
