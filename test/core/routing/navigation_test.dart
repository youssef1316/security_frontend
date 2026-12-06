import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/routing/nav_items.dart';
import 'package:frontend/core/routing/role_scaffold.dart';
import 'package:frontend/core/routing/routes.dart';
import 'package:frontend/core/ui/widgets/rail_identity.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:go_router/go_router.dart';

import '../ui/support.dart';
import '../../support/fakes.dart';
import '../../support/harness.dart';

List<String> labels(AppUser user, [Role? active]) =>
    navItemsFor(user, active).map((i) => i.label).toList();

void main() {
  group('navItemsFor (APP_FLOW 7.1)', () {
    const common = ['Announcements', 'Account', 'Security guidance'];

    test('one menu per role', () {
      expect(labels(makeUser(global: {Role.student})), [
        'My courses',
        'My submissions',
        'My grades',
        ...common,
      ]);
      expect(labels(makeUser(global: {Role.ta})), [
        'Teaching offerings',
        ...common,
      ]);
      expect(labels(makeUser(global: {Role.lecturer})), [
        'Teaching offerings',
        ...common,
      ]);
      expect(labels(makeUser(global: {Role.courseDirector})), [
        'Directed offerings',
        'Create course',
        ...common,
      ]);
      expect(labels(makeUser(global: {Role.studentsAdmin})), [
        'Offerings (enrolments)',
        'Student accounts',
        ...common,
      ]);
      expect(labels(makeUser(global: {Role.systemAdmin})), [
        'Users',
        'Global announcements',
        'Incidents',
        'Login attempts',
        'Audit log',
        'Access report',
        ...common,
      ]);
    });

    test('Students Admin and System Admin menus have no course content', () {
      for (final role in [Role.studentsAdmin, Role.systemAdmin]) {
        final locations = navItemsFor(
          makeUser(global: {role}),
          role,
        ).map((i) => i.location);
        expect(
          locations.where(
            (l) => const {
              'student',
              'offerings',
              'staff',
            }.contains(l.split('/')[1]),
          ),
          isEmpty,
        );
      }
    });

    test('the active role picks the menu, an unheld role is ignored', () {
      final user = makeUser(global: {Role.lecturer, Role.student});
      expect(labels(user), contains('Teaching offerings'));
      expect(labels(user, Role.student), contains('My grades'));
      expect(labels(user, Role.systemAdmin), contains('Teaching offerings'));
    });

    test('every menu location is a known, role-allowed route', () {
      for (final role in Role.values) {
        for (final item in navItemsFor(makeUser(global: {role}), role)) {
          expect(matchesKnownRoute(item.location), isTrue, reason: item.label);
        }
      }
    });

    test('switchableRoles: one entry per landing page', () {
      expect(switchableRoles(makeUser(global: {Role.student})), [Role.student]);
      expect(switchableRoles(makeUser(global: {Role.ta, Role.lecturer})), [
        Role.lecturer,
      ]);
      expect(
        switchableRoles(
          makeUser(global: {Role.student, Role.courseDirector, Role.ta}),
        ),
        [Role.courseDirector, Role.ta, Role.student],
      );
    });
  });

  group('RoleScaffold', () {
    Future<FakeSessionController> pump(
      WidgetTester tester,
      AppUser user, {
      double width = 1000,
    }) async {
      setWindow(tester, width, 900);
      final session = FakeSessionController(SessionSignedIn(user));
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                const RoleScaffold(title: 'Home', body: Text('content')),
          ),
          GoRoute(
            path: '/staff/offerings',
            builder: (_, _) =>
                const RoleScaffold(title: 'Teaching', body: Text('staff')),
          ),
          GoRoute(
            path: '/student/courses',
            builder: (_, _) =>
                const RoleScaffold(title: 'Courses', body: Text('student')),
          ),
          GoRoute(
            path: '/account',
            builder: (_, _) =>
                const RoleScaffold(title: 'Acct', body: Text('account page')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sessionControllerProvider.overrideWith(() => session)],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return session;
    }

    testWidgets('a single-role user gets no role switcher', (tester) async {
      await pump(tester, makeUser(global: {Role.student}), width: 500);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      expect(find.text('Menu for role'), findsNothing);
      expect(find.text('My courses'), findsOneWidget);
    });

    testWidgets('a multi-role user can switch the menu and the landing page', (
      tester,
    ) async {
      await pump(
        tester,
        makeUser(global: {Role.lecturer, Role.student}),
        width: 500,
      );
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      // The default is the landing role (Lecturer).
      expect(find.text('Teaching offerings'), findsOneWidget);
      expect(find.text('My courses'), findsNothing);
      expect(find.text('Menu for role'), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<Role>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Student').last);
      await tester.pumpAndSettle();
      // The landing page of the chosen role opened.
      expect(find.text('student'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      expect(find.text('My courses'), findsOneWidget);
      expect(find.text('Teaching offerings'), findsNothing);
    });

    testWidgets('the user menu has Account, Security guidance, Sign out', (
      tester,
    ) async {
      final session = await pump(tester, makeUser(fullName: 'Grace Hopper'));
      await tester.tap(find.byTooltip('Account menu'));
      await tester.pumpAndSettle();
      expect(find.text('Grace Hopper'), findsWidgets);
      expect(find.text('Account'), findsWidgets);
      expect(find.text('Security guidance'), findsWidgets);
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(session.logouts, [null]);
    });

    testWidgets('the rail shows on a wide screen, the drawer on a narrow one', (
      tester,
    ) async {
      await pump(tester, makeUser());
      expect(find.byType(NavigationRail), findsOneWidget);
      await pump(tester, makeUser(), width: 400);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byIcon(Icons.menu), findsOneWidget);
    });

    group('identity line at the foot of the rail', () {
      Finder identity(String text) => find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText() == text,
      );

      testWidgets('extended rail: who is signed in and the active role', (
        tester,
      ) async {
        await pump(
          tester,
          makeUser(fullName: 'Grace Hopper', global: {Role.lecturer}),
          width: 1280,
        );
        expect(find.byType(RailIdentity), findsOneWidget);
        expect(
          identity('Signed in as\nGrace Hopper · Lecturer'),
          findsOneWidget,
        );
        // One text widget: an exact search for the name or role finds no
        // extra match.
        expect(find.text('Grace Hopper'), findsNothing);
        expect(find.text('Lecturer'), findsNothing);
        // It sits at the foot of the rail, under the destinations.
        final foot = tester.getBottomLeft(find.byType(RailIdentity)).dy;
        expect(foot, closeTo(900, 0.5));
      });

      testWidgets('it follows the active role', (tester) async {
        await pump(
          tester,
          makeUser(
            fullName: 'Grace Hopper',
            global: {Role.lecturer, Role.student},
          ),
          width: 1280,
        );
        expect(identity('Signed in as\nGrace Hopper · Lecturer'), findsOne);
        await tester.tap(find.byTooltip('Account menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Menu: Student'));
        await tester.pumpAndSettle();
        expect(identity('Signed in as\nGrace Hopper · Student'), findsOne);
      });

      testWidgets('compact rail (1000): not shown', (tester) async {
        await pump(tester, makeUser(), width: 1000);
        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(RailIdentity), findsNothing);
      });

      testWidgets('drawer (500): not shown', (tester) async {
        await pump(tester, makeUser(), width: 500);
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();
        expect(find.byType(Drawer), findsOneWidget);
        expect(find.byType(RailIdentity), findsNothing);
      });

      testWidgets('rail hidden: not shown', (tester) async {
        await pump(tester, makeUser(), width: 1280);
        expect(find.byType(RailIdentity), findsOneWidget);
        await tester.tap(find.byTooltip('Hide menu'));
        await tester.pumpAndSettle();
        expect(find.byType(RailIdentity), findsNothing);
      });

      testWidgets('long name at text scale 2.0: ellipsis, no overflow', (
        tester,
      ) async {
        setWindow(tester, 1280, 900);
        final session = FakeSessionController(
          SessionSignedIn(
            makeUser(
              fullName:
                  'Alexandra Bartholomew Montgomery-Featherstonehaugh '
                  'The Third of Westminster',
              global: {Role.courseDirector},
            ),
          ),
        );
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) =>
                  const RoleScaffold(title: 'Home', body: Text('content')),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sessionControllerProvider.overrideWith(() => session)],
            child: MaterialApp.router(
              routerConfig: router,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RailIdentity), findsOneWidget);
        expect(tester.takeException(), isNull);
        final text = tester.widget<Text>(
          find.descendant(
            of: find.byType(RailIdentity),
            matching: find.byType(Text),
          ),
        );
        expect(text.overflow, TextOverflow.ellipsis);
        expect(text.maxLines, isNotNull);
      });
    });

    testWidgets('a signed-out page has no menu', (tester) async {
      setWindow(tester, 1000, 800);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionControllerProvider.overrideWith(
              () => FakeSessionController(const SessionSignedOut()),
            ),
          ],
          child: testApp(
            const RoleScaffold(title: 'Public', body: Text('public body')),
          ),
        ),
      );
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byTooltip('Account menu'), findsNothing);
      expect(find.text('public body'), findsOneWidget);
    });
  });
}
