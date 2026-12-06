import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/failure_messages.dart';
import 'package:frontend/core/routing/routes.dart';
import 'package:frontend/core/ui/app_theme.dart';
import 'package:frontend/features/admin/admin_providers.dart';
import 'package:frontend/features/admin/admin_strings.dart';
import 'package:frontend/features/admin/presentation/viewmodels/create_account_view_model.dart';
import 'package:frontend/features/admin/presentation/viewmodels/user_account_view_model.dart';
import 'package:frontend/features/admin/presentation/viewmodels/users_list_view_model.dart';
import 'package:frontend/features/admin/domain/accounts_scope.dart';
import 'package:frontend/features/announcements/announcements_providers.dart';
import 'package:frontend/features/announcements/announcements_routes.dart';
import 'package:frontend/features/students_admin/students_admin_routes.dart';
import 'package:frontend/features/students_admin/students_admin_strings.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/support.dart';
import '../../support/fakes.dart';
import '../../support/harness.dart';
import '../admin/admin_support.dart';

const _list = '/students-admin/students/accounts';

final _contentWords = RegExp(
  r'material|assignment|submission|grade|grading|upload|syllabus|lecture note',
  caseSensitive: false,
);

FakeAdminRepository _repo() => FakeAdminRepository(
  users: [
    adminUser(
      's1',
      email: 'stella@example.com',
      name: 'Stella <b>x</b>',
      roles: [globalRole(Role.student)],
    ),
    adminUser(
      's2',
      email: 'sam.s@example.com',
      name: 'Sam Student',
      universityId: null,
      isActive: false,
      mustChange: true,
      roles: [globalRole(Role.student)],
    ),
  ],
);

/// The student-account pages over a fake repository. The System Admin's
/// repository is a second fake: it must never be touched.
class StudentAccountsApp {
  StudentAccountsApp({FakeAdminRepository? repo})
    : repo = repo ?? _repo(),
      adminRepo = FakeAdminRepository(users: [adminUser('x')]);

  final FakeAdminRepository repo;
  final FakeAdminRepository adminRepo;
  late GoRouter router;

  List<Override> get overrides => [
    sessionControllerProvider.overrideWith(
      () => FakeSessionController(
        SessionSignedIn(
          makeUser(
            id: 'sa',
            fullName: 'Sia Students-Admin',
            global: const {Role.studentsAdmin},
          ),
        ),
      ),
    ),
    studentAccountsRepositoryProvider.overrideWithValue(repo),
    adminRepositoryProvider.overrideWithValue(adminRepo),
    announcementRepositoryProvider.overrideWithValue(FakeGlobalAnnouncements()),
  ];

  Future<void> pump(
    WidgetTester tester,
    String location, {
    double width = 1200,
  }) async {
    setWindow(tester, width, 900);
    await tester.pumpWidget(const SizedBox.shrink());
    router = GoRouter(
      initialLocation: location,
      routes: [...studentsAdminRoutes, ...announcementsRoutes],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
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

Future<void> _closeSecretDialog(WidgetTester tester) async {
  await tester.tap(find.byType(CheckboxListTile));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Close'));
  await tester.pumpAndSettle();
}

void _expectNoContentText(WidgetTester tester) {
  for (final t in allTexts(tester)) {
    expect(_contentWords.hasMatch(t), isFalse, reason: '"$t" is content text');
  }
}

void main() {
  group('the student accounts list', () {
    testWidgets('shows the students only, with no roles column, panel or '
        'access link', (tester) async {
      final a = StudentAccountsApp();
      await a.pump(tester, _list);
      expect(find.text(StudentsAdminStrings.accountsTitle), findsWidgets);
      expect(find.text('stella@example.com'), findsOneWidget);
      expect(find.text('Stella <b>x</b>'), findsOneWidget);
      expect(find.text('sam.s@example.com'), findsOneWidget);
      expect(find.text('Roles'), findsNothing);
      expect(find.text('Deactivated'), findsOneWidget);
      expect(find.text(StudentsAdminStrings.createAccount), findsOneWidget);
      // Only the student-account route was asked; the admin one never.
      expect(a.repo.listCalls, isNotEmpty);
      expect(a.adminRepo.listCalls, isEmpty);
      _expectNoContentText(tester);
    });

    testWidgets('an empty list says so', (tester) async {
      final a = StudentAccountsApp(repo: FakeAdminRepository());
      await a.pump(tester, _list);
      expect(find.text(StudentsAdminStrings.noAccounts), findsOneWidget);
    });

    testWidgets('search is debounced and goes to the student-account repo', (
      tester,
    ) async {
      final a = StudentAccountsApp();
      await a.pump(tester, _list);
      await tester.enterText(
        find.widgetWithText(TextField, AdminStrings.searchLabel),
        'sam',
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(a.repo.listCalls.last.query, 'sam');
      expect(find.text('sam.s@example.com'), findsOneWidget);
      expect(find.text('stella@example.com'), findsNothing);
      expect(a.adminRepo.listCalls, isEmpty);
    });

    testWidgets('a row opens the student account page', (tester) async {
      final a = StudentAccountsApp();
      await a.pump(tester, _list);
      await tapVisible(tester, find.text('Stella <b>x</b>'));
      expect(a.location, '$_list/s1');
      expect(find.text(StudentsAdminStrings.backToAccounts), findsOneWidget);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow', (tester) async {
        final a = StudentAccountsApp();
        await a.pump(tester, _list, width: width);
        expect(tester.takeException(), isNull);
        expect(find.text('stella@example.com'), findsOneWidget);
      });
    }
  });

  group('create a student account', () {
    testWidgets('the form has no role and no department picker, and sends '
        'no role', (tester) async {
      final a = StudentAccountsApp();
      await a.pump(tester, _list);
      await tester.tap(find.text(StudentsAdminStrings.createAccount));
      await tester.pumpAndSettle();
      expect(find.text(StudentsAdminStrings.createdAsStudent), findsOneWidget);
      expect(find.text(AdminStrings.roleLabel), findsNothing);
      expect(find.text(AdminStrings.departmentLabel), findsNothing);
      // Course Director is never offered here.
      expect(find.text('Course Director'), findsNothing);
      expect(find.text(AdminStrings.departmentRequiredLabel), findsNothing);
      await enter(tester, 'Email', 'new@example.com');
      await enter(tester, 'Full name', 'New Student');
      await enter(tester, 'University ID (optional)', 'U777');
      await tester.tap(dialogButton('Create'));
      await tester.pumpAndSettle();

      final input = a.repo.created.single;
      expect(input.email, 'new@example.com');
      expect(input.fullName, 'New Student');
      expect(input.universityId, 'U777');
      expect(input.marker, isNull);
      expect(input.departmentId, isNull);
      expect(a.adminRepo.created, isEmpty);

      // The one-time dialog shows the password; no provider keeps it.
      expect(find.text(secretPassword), findsOneWidget);
      final c = a.container(tester);
      for (final s in <Object?>[
        c.read(createAccountViewModelProvider(scope: AccountsScope.students)),
        c.read(usersListViewModelProvider(scope: AccountsScope.students)),
      ]) {
        expect(s.toString().contains(secretPassword), isFalse);
      }
      await _closeSecretDialog(tester);
      expect(find.text(secretPassword), findsNothing);
      for (final t in allTexts(tester)) {
        expect(t.contains(secretPassword), isFalse, reason: t);
      }
      expect(find.text(StudentsAdminStrings.accountCreated), findsOneWidget);
      expect(find.text('new@example.com'), findsOneWidget);
    });

    testWidgets('a taken email shows the field message', (tester) async {
      final repo = _repo()
        ..createFailure = const ConflictFailure(code: 'user.email_taken');
      final a = StudentAccountsApp(repo: repo);
      await a.pump(tester, _list);
      await tester.tap(find.text(StudentsAdminStrings.createAccount));
      await tester.pumpAndSettle();
      await enter(tester, 'Email', 'stella@example.com');
      await enter(tester, 'Full name', 'Stella Again');
      await tester.tap(dialogButton('Create'));
      await tester.pumpAndSettle();
      expect(find.text(AdminStrings.emailTaken), findsOneWidget);
      expect(find.text(secretPassword), findsNothing);
    });
  });

  group('the student account page', () {
    testWidgets('shows the profile and status, never roles or the access '
        'report', (tester) async {
      final a = StudentAccountsApp();
      await a.pump(tester, '$_list/s1');
      expect(find.text('Stella <b>x</b>'), findsWidgets);
      expect(find.text(AdminStrings.profileTitle), findsOneWidget);
      expect(find.text(AdminStrings.statusTitle), findsOneWidget);
      expect(find.text(AdminStrings.deactivate), findsOneWidget);
      expect(find.text(AdminStrings.resetPassword), findsOneWidget);
      expect(find.text(AdminStrings.forceLogout), findsOneWidget);
      expect(find.text(AdminStrings.rolesTitle), findsNothing);
      expect(find.text(AdminStrings.assignRole), findsNothing);
      expect(find.text(AdminStrings.viewAccessReport), findsNothing);
      expect(find.text(AdminStrings.departmentLabel), findsNothing);
      expect(find.textContaining('Assign '), findsNothing);
      _expectNoContentText(tester);
      expect(a.adminRepo.listCalls, isEmpty);
    });

    testWidgets('save sends only the changed fields to the student route', (
      tester,
    ) async {
      final a = StudentAccountsApp();
      await a.pump(tester, '$_list/s1');
      await enter(tester, AdminStrings.fullNameLabel, 'Stella Renamed');
      await tapVisible(tester, find.text(AdminStrings.save));
      final update = a.repo.updates.single;
      expect(update.$1, 's1');
      expect(update.$2.fullName, 'Stella Renamed');
      expect(update.$2.universityId, isNull);
      expect(update.$2.departmentId, isNull);
      expect(update.$2.isActive, isNull);
      expect(a.adminRepo.updates, isEmpty);
    });

    testWidgets('deactivate warns, sends {isActive: false}, then activate '
        'comes back', (tester) async {
      final a = StudentAccountsApp();
      await a.pump(tester, '$_list/s1');
      await tapVisible(tester, find.text(AdminStrings.deactivate));
      expect(find.textContaining('This ends all their sessions.'), findsOne);
      await tester.tap(find.widgetWithText(FilledButton, 'Deactivate'));
      await tester.pumpAndSettle();
      expect(a.repo.updates.single.$2.isActive, isFalse);
      expect(find.text(AdminStrings.deactivatedNotice), findsOneWidget);
      expect(find.text(AdminStrings.activate), findsOneWidget);

      await tapVisible(tester, find.text(AdminStrings.activate));
      await tester.tap(find.widgetWithText(FilledButton, 'Activate'));
      await tester.pumpAndSettle();
      expect(a.repo.updates.last.$2.isActive, isTrue);
      expect(find.text(AdminStrings.deactivate), findsOneWidget);
    });

    testWidgets('a new temporary password is shown once and then gone', (
      tester,
    ) async {
      final a = StudentAccountsApp();
      await a.pump(tester, '$_list/s1');
      await tapVisible(tester, find.text(AdminStrings.resetPassword));
      await tester.tap(find.widgetWithText(FilledButton, 'Reset password'));
      await tester.pumpAndSettle();
      expect(a.repo.resets, ['s1']);
      expect(a.adminRepo.resets, isEmpty);
      expect(find.text(secretPassword), findsOneWidget);
      final c = a.container(tester);
      for (final s in <Object?>[
        c.read(
          userAccountViewModelProvider('s1', scope: AccountsScope.students),
        ),
        c.read(usersListViewModelProvider(scope: AccountsScope.students)),
      ]) {
        expect(s.toString().contains(secretPassword), isFalse);
      }
      await _closeSecretDialog(tester);
      expect(find.text(secretPassword), findsNothing);
      for (final t in allTexts(tester)) {
        expect(t.contains(secretPassword), isFalse, reason: t);
      }
    });

    testWidgets('force logout confirms, calls the student route and says how '
        'many sessions ended', (tester) async {
      final a = StudentAccountsApp();
      await a.pump(tester, '$_list/s1');
      await tapVisible(tester, find.text(AdminStrings.forceLogout));
      await tester.tap(find.widgetWithText(FilledButton, 'End sessions'));
      await tester.pumpAndSettle();
      expect(a.repo.logouts, ['s1']);
      expect(a.adminRepo.logouts, isEmpty);
      expect(find.text(AdminStrings.sessionsEnded(2)), findsOneWidget);
    });

    testWidgets('a role action is refused and never sent', (tester) async {
      final a = StudentAccountsApp();
      await a.pump(tester, '$_list/s1');
      final c = a.container(tester);
      final notifier = c.read(
        userAccountViewModelProvider(
          's1',
          scope: AccountsScope.students,
        ).notifier,
      );
      await notifier.assignRole(Role.systemAdmin);
      await notifier.revokeRole(Role.studentsAdmin);
      expect(a.repo.assigned, isEmpty);
      expect(a.repo.revoked, isEmpty);
      expect(a.adminRepo.assigned, isEmpty);
    });

    testWidgets('there is no delete button, and a delete is refused and never '
        'sent', (tester) async {
      final a = StudentAccountsApp();
      await a.pump(tester, '$_list/s1');
      expect(find.text(AdminStrings.deleteAccount), findsNothing);
      final c = a.container(tester);
      final deleted = await c
          .read(
            userAccountViewModelProvider(
              's1',
              scope: AccountsScope.students,
            ).notifier,
          )
          .deleteAccount();
      expect(deleted, isFalse);
      expect(a.repo.deleted, isEmpty);
      expect(a.adminRepo.deleted, isEmpty);
    });

    testWidgets('a target that is not a student account shows the not-found '
        'view with a way back', (tester) async {
      final a = StudentAccountsApp();
      await a.pump(tester, '$_list/zz');
      expect(find.text(notFoundMessage), findsOneWidget);
      await tapVisible(tester, find.text(StudentsAdminStrings.backToAccounts));
      expect(a.location, _list);
    });

    testWidgets('a 404 on an action shows the fixed message', (tester) async {
      final repo = _repo()..resetFailure = const NotFoundFailure();
      final a = StudentAccountsApp(repo: repo);
      await a.pump(tester, '$_list/s1');
      await tapVisible(tester, find.text(AdminStrings.resetPassword));
      await tester.tap(find.widgetWithText(FilledButton, 'Reset password'));
      await tester.pumpAndSettle();
      expect(find.text(secretPassword), findsNothing);
      expect(find.text(const NotFoundFailure().userMessage), findsWidgets);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow', (tester) async {
        final a = StudentAccountsApp();
        await a.pump(tester, '$_list/s1', width: width);
        expect(tester.takeException(), isNull);
        expect(find.text(AdminStrings.forceLogout), findsOneWidget);
      });
    }
  });

  group('routing and content rules', () {
    test('the routes belong to the Students Admin prefix', () {
      expect(rolesForPath(Routes.studentAccounts), {Role.studentsAdmin});
      expect(rolesForPath(Routes.studentAccount('s1')), {Role.studentsAdmin});
      expect(
        matchesKnownRoute('/students-admin/students/accounts/abc'),
        isTrue,
      );
      expect(Routes.studentAccount('a/b'), contains('a%2Fb'));
      expect(() => Routes.studentAccount('..'), throwsArgumentError);
    });

    test('the System Admin routes stay System Admin only', () {
      expect(rolesForPath(Routes.users), {Role.systemAdmin});
      expect(rolesForPath(Routes.user('u1')), {Role.systemAdmin});
    });

    test('the student-account pages never link to course content', () {
      final files = [
        ...Directory(
          'lib/features/admin/presentation',
        ).listSync(recursive: true).whereType<File>(),
        File('lib/features/students_admin/students_admin_strings.dart'),
      ].where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'));
      for (final file in files) {
        final source = file.readAsStringSync();
        for (final match in RegExp(r'Routes\.\w+').allMatches(source)) {
          // Account pages may use the user routes, the two student-account
          // routes and the list page only; never an offering route.
          expect(
            const {
              'Routes.users',
              'Routes.user',
              'Routes.studentAccounts',
              'Routes.studentAccount',
              'Routes.adminAnnouncements',
              'Routes.announcements',
            }.contains(match.group(0)),
            isTrue,
            reason: '${match.group(0)} in ${file.path}',
          );
        }
      }
    });
  });
}
