import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/utils/date_format.dart';
import 'package:frontend/features/courses/courses_providers.dart';
import 'package:frontend/features/courses/presentation/viewmodels/offering_summary_provider.dart';
import 'package:frontend/features/courses/presentation/widgets/hash_text.dart';

import '../../support/fakes.dart';
import '../../support/harness.dart';
import '../student_support.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

int tabIndex(WidgetTester tester) =>
    DefaultTabController.of(tester.element(find.byType(TabBar))).index;

void main() {
  const notFound = 'This item was not found or you do not have access to it.';

  group('MyCoursesPage', () {
    testWidgets('lists the offerings and flags a completed one', (
      tester,
    ) async {
      final app = StudentApp(
        offerings: FakeOfferingRepository(
          student: [
            offering('o1'),
            offering(
              'o2',
              code: 'CS202',
              title: 'Networks',
              term: 'Spring',
              readOnly: true,
            ),
          ],
        ),
      );
      await app.pump(tester, '/student/courses');
      expect(find.text('CS101'), findsOneWidget);
      expect(find.text('Intro to Security'), findsOneWidget);
      expect(find.text('CS202'), findsOneWidget);
      expect(find.text('2026/27'), findsNWidgets(2));
      expect(find.text('Spring'), findsOneWidget);
      expect(find.text('1 Sep 2026 to 15 Jan 2027'), findsNWidgets(2));
      // One completed enrolment: one Read-only chip, one Active.
      expect(find.text('Read-only'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      // The announcements panel is above the list.
      expect(find.text('Latest announcements'), findsOneWidget);
    });

    testWidgets('opening a course shows its materials', (tester) async {
      final app = StudentApp(
        offerings: FakeOfferingRepository(student: [offering('o1')]),
      );
      await app.pump(tester, '/student/courses');
      await tapVisible(tester, find.text('Open'));
      expect(app.location, '/offerings/o1/materials');
      expect(find.text('CS101 · Intro to Security'), findsOneWidget);
    });

    testWidgets('an empty list and an error have their own states', (
      tester,
    ) async {
      final empty = StudentApp(offerings: FakeOfferingRepository());
      await empty.pump(tester, '/student/courses');
      expect(
        find.text('You are not enrolled in any course yet.'),
        findsOneWidget,
      );

      final broken = StudentApp(
        offerings: FakeOfferingRepository(failure: const ForbiddenFailure()),
      );
      await broken.pump(tester, '/student/courses');
      expect(
        find.text('You do not have permission to do this.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('server text with markup is shown literally', (tester) async {
      final app = StudentApp(
        offerings: FakeOfferingRepository(
          student: [offering('o1', title: '<b>x</b>')],
        ),
      );
      await app.pump(tester, '/student/courses');
      expect(find.text('<b>x</b>'), findsOneWidget);
    });
  });

  group('offering shell', () {
    testWidgets('shows the header and a tab bar that switches routes', (
      tester,
    ) async {
      final app = StudentApp(
        offerings: FakeOfferingRepository(
          student: [offering('o1', readOnly: true)],
        ),
      );
      await app.pump(tester, '/offerings/o1/materials');
      expect(find.text('CS101 · Intro to Security'), findsOneWidget);
      expect(find.text('2026/27 · Autumn'), findsOneWidget);
      expect(find.text('Read-only'), findsOneWidget);
      expect(find.byType(Tab), findsNWidgets(3));
      expect(tabIndex(tester), 0);

      Finder tab(String label) =>
          find.descendant(of: find.byType(TabBar), matching: find.text(label));
      await tester.tap(tab('Assignments'));
      await tester.pumpAndSettle();
      expect(app.location, '/offerings/o1/assignments');
      expect(tabIndex(tester), 1);
      expect(find.text('CS101 · Intro to Security'), findsOneWidget);

      await tester.tap(tab('Announcements'));
      await tester.pumpAndSettle();
      expect(app.location, '/offerings/o1/announcements');
      expect(tabIndex(tester), 2);

      await tester.tap(tab('Materials'));
      await tester.pumpAndSettle();
      expect(app.location, '/offerings/o1/materials');
      expect(tabIndex(tester), 0);
    });

    testWidgets('a tab can be reached and activated with the keyboard', (
      tester,
    ) async {
      final app = StudentApp(
        offerings: FakeOfferingRepository(student: [offering('o1')]),
      );
      await app.pump(tester, '/offerings/o1/materials');
      // Focus the "Assignments" tab, then press Enter.
      Focus.of(
        tester.element(
          find.descendant(
            of: find.byType(TabBar),
            matching: find.text('Assignments'),
          ),
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(app.location, '/offerings/o1/assignments');
    });

    testWidgets('an offering that is not in the list is "not found"', (
      tester,
    ) async {
      final app = StudentApp(
        offerings: FakeOfferingRepository(student: [offering('other')]),
      );
      await app.pump(tester, '/offerings/o1/materials');
      expect(find.text(notFound), findsOneWidget);
      expect(find.text('Back to my courses'), findsOneWidget);
      expect(find.byType(Tab), findsNothing);
    });

    testWidgets('a failing lookup shows its message and Try again', (
      tester,
    ) async {
      final app = StudentApp(
        offerings: FakeOfferingRepository(failure: const NetworkFailure()),
      );
      await app.pump(tester, '/offerings/o1/materials');
      expect(
        find.text(
          'Cannot reach the server. Check your connection and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  group('offeringSummaryProvider', () {
    ProviderContainer containerFor(
      FakeOfferingRepository repo,
      SessionState session,
    ) {
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          sessionControllerProvider.overrideWith(
            () => FakeSessionController(session),
          ),
          offeringRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('a student finds the offering in the student list', () async {
      final repo = FakeOfferingRepository(student: [offering('o1')]);
      final container = containerFor(
        repo,
        SessionSignedIn(makeUser(global: {Role.student})),
      );
      final summary = await container.read(
        offeringSummaryProvider('o1').future,
      );
      expect(summary.courseCode, 'CS101');
      expect(repo.calls, ['student 1 100']);
    });

    test('a TA or Lecturer finds it in the staff list', () async {
      final repo = FakeOfferingRepository(
        student: [offering('o1', code: 'WRONG')],
        staff: [offering('o1', code: 'STAFF')],
      );
      final container = containerFor(
        repo,
        SessionSignedIn(staffUser('o1', role: Role.ta)),
      );
      final summary = await container.read(
        offeringSummaryProvider('o1').future,
      );
      expect(summary.courseCode, 'STAFF');
      expect(repo.calls, ['staff 1 100']);
    });

    test('not found is a NotFoundFailure', () async {
      final repo = FakeOfferingRepository(student: [offering('o2')]);
      final container = containerFor(
        repo,
        SessionSignedIn(makeUser(global: {Role.student})),
      );
      await expectLater(
        container.read(offeringSummaryProvider('o1').future),
        throwsA(const NotFoundFailure()),
      );
    });
  });

  group('MaterialsPage', () {
    testWidgets('shows title, type, size, date and a shortened SHA-256', (
      tester,
    ) async {
      final m = material('m1');
      final app = StudentApp(
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        materials: FakeMaterialRepository([m]),
      );
      await app.pump(tester, '/offerings/o1/materials');
      expect(find.text('Lecture 1'), findsOneWidget);
      expect(find.text('application/pdf'), findsOneWidget);
      expect(find.text('2 KB'), findsOneWidget);
      expect(find.text(formatDate(m.createdAt)), findsOneWidget);
      // 12 characters, selectable, with the full value in a tooltip.
      expect(find.text('abcdef012345'), findsOneWidget);
      expect(find.text(m.sha256), findsNothing);
      expect(shortHash(m.sha256), 'abcdef012345');
      expect(find.byType(SelectableText), findsOneWidget);
      expect(find.byTooltip(m.sha256), findsOneWidget);
      expect(
        find.text('If the download does not start, reload the list.'),
        findsOneWidget,
      );
      // A student has no staff actions.
      expect(find.text('Upload'), findsNothing);
      expect(find.text('Delete'), findsNothing);
    });

    testWidgets('Download calls the downloader with the API path', (
      tester,
    ) async {
      final app = StudentApp(
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        materials: FakeMaterialRepository([material('m1'), material('m 2')]),
      );
      await app.pump(tester, '/offerings/o1/materials');
      await tapVisible(tester, find.text('Download').first);
      expect(app.downloads, ['/api/offerings/o1/materials/m1/download']);
      await tapVisible(tester, find.text('Download').last);
      expect(app.downloads.last, '/api/offerings/o1/materials/m%202/download');
    });

    testWidgets('a title with markup is plain text; empty has a text', (
      tester,
    ) async {
      final app = StudentApp(
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        materials: FakeMaterialRepository([material('m1', title: '<b>x</b>')]),
      );
      await app.pump(tester, '/offerings/o1/materials');
      expect(find.text('<b>x</b>'), findsOneWidget);

      final empty = StudentApp(
        offerings: FakeOfferingRepository(student: [offering('o1')]),
      );
      await empty.pump(tester, '/offerings/o1/materials');
      expect(find.text('There are no materials yet.'), findsOneWidget);
    });

    testWidgets('a staff user sees the same list through the staff lookup', (
      tester,
    ) async {
      final app = StudentApp(
        user: staffUser('o1'),
        offerings: FakeOfferingRepository(
          staff: [
            offering('o1', roles: ['Lecturer']),
          ],
        ),
        materials: FakeMaterialRepository([material('m1')]),
      );
      await app.pump(tester, '/offerings/o1/materials');
      expect(find.text('CS101 · Intro to Security'), findsOneWidget);
      expect(find.text('Lecture 1'), findsOneWidget);
    });
  });

  group('responsive layout', () {
    for (final width in [360.0, 1280.0]) {
      testWidgets('materials and courses render without overflow at $width', (
        tester,
      ) async {
        final long = 'A very long course title ' * 6;
        final app = StudentApp(
          offerings: FakeOfferingRepository(
            student: [offering('o1', title: long, readOnly: true)],
          ),
          materials: FakeMaterialRepository([material('m1', title: 'x' * 90)]),
        );
        await app.pump(tester, '/student/courses', width: width);
        expect(tester.takeException(), isNull);
        await app.pump(tester, '/offerings/o1/materials', width: width);
        expect(tester.takeException(), isNull);
        expect(find.byType(Tab), findsNWidgets(3));
      });
    }
  });
}
