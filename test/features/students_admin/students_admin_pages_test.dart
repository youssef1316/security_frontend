import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/routing/nav_items.dart';
import 'package:frontend/core/routing/routes.dart';
import 'package:frontend/core/ui/widgets/status_chip.dart';
import 'package:frontend/core/utils/date_format.dart';
import 'package:frontend/features/announcements/announcements_strings.dart';
import 'package:frontend/features/students_admin/domain/entities/enrolment_status.dart';

import '../../support/harness.dart' show makeUser;
import 'students_admin_support.dart';

const _notFound = 'This item was not found or you do not have access to it.';
const _url = '/students-admin/offerings/o1/enrolments';

FakeStudentsAdminRepository _repo({int offerings = 2}) =>
    FakeStudentsAdminRepository(
      offerings: [
        for (var i = 1; i <= offerings; i++)
          adminOffering('o$i', code: 'CS10$i', title: 'Intro to Security $i'),
      ],
      enrolments: [
        enrolment('e1', name: 'Alice <b>x</b>', universityId: 'U1001'),
        enrolment(
          'e2',
          name: 'Bob Builder',
          universityId: null,
          status: EnrolmentStatus.withdrawn,
        ),
        enrolment(
          'e3',
          name: 'Cara Coder',
          universityId: 'U3003',
          status: EnrolmentStatus.completed,
        ),
      ],
      students: [
        lookup('p1', name: 'Alice Adams', universityId: 'A1'),
        lookup('p2', name: 'Alan Turing', universityId: 'A2'),
        lookup('p3', name: 'Bob <i>Brown</i>', universityId: 'B3'),
      ],
    );

/// Every text a screen reader or an eye can find in the tree: `Text`,
/// tooltips and semantics labels.
List<String> _allTexts(WidgetTester tester) {
  final texts = <String>[];
  for (final w in tester.widgetList<Text>(find.byType(Text))) {
    texts.add(w.data ?? w.textSpan?.toPlainText() ?? '');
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

final _contentWords = RegExp(
  r'material|assignment|submission|grade|grading|upload|syllabus|lecture note',
  caseSensitive: false,
);

void _expectNoContentUi(WidgetTester tester, {String? where}) {
  final texts = _allTexts(tester);
  for (final t in texts) {
    expect(
      _contentWords.hasMatch(t),
      isFalse,
      reason: '"$t" mentions course content ${where ?? ''}',
    );
    // Global announcements (the panel on the landing page) are the only
    // allowed mention of announcements: never the per-offering ones.
    if (t.toLowerCase().contains('announcement')) {
      expect(
        {
          AnnouncementsStrings.latest,
          AnnouncementsStrings.empty,
          // The menu entry of the global announcements (every role has it).
          AnnouncementsStrings.title,
        }.contains(t),
        isTrue,
        reason: '"$t" is not the global announcements panel ${where ?? ''}',
      );
    }
  }
  // No course-content, student-facing or Course Director controls.
  expect(find.textContaining('Email'), findsNothing);
  expect(find.textContaining('email'), findsNothing);
}

void main() {
  group('StudentsAdminOfferingsPage', () {
    testWidgets('lists code, title, year and term only, with the latest '
        'global announcements above', (tester) async {
      final a = StudentsAdminApp(repo: _repo());
      await a.pump(tester, '/students-admin/offerings');
      expect(find.text('Latest announcements'), findsOneWidget);
      for (final header in ['Code', 'Title', 'Year', 'Term']) {
        expect(find.text(header), findsOneWidget);
      }
      // The only other column is the actions column.
      expect(find.byType(DataColumn), findsNothing);
      expect(find.text('CS101'), findsOneWidget);
      expect(find.text('CS102'), findsOneWidget);
      expect(find.text('Intro to Security 1'), findsOneWidget);
      expect(find.text('2026/27'), findsNWidgets(2));
      expect(find.text('Term 1'), findsNWidgets(2));
      expect(find.text('Enrolments'), findsNWidgets(2));
      // No dates and nothing else about the offering.
      expect(find.textContaining('Sep'), findsNothing);
      expect(find.textContaining('Director'), findsNothing);
      expect(find.textContaining('Dates'), findsNothing);
      expect(a.repo.offeringCalls, ['1 20']);
    });

    testWidgets('the Enrolments button and a row tap open the enrolments', (
      tester,
    ) async {
      final a = StudentsAdminApp(repo: _repo());
      await a.pump(tester, '/students-admin/offerings');
      await tapVisible(tester, find.text('Enrolments').first);
      expect(a.location, '/students-admin/offerings/o1/enrolments');
      await a.pump(tester, '/students-admin/offerings');
      await tapVisible(tester, find.text('Intro to Security 2'));
      expect(a.location, '/students-admin/offerings/o2/enrolments');
    });

    testWidgets('an id is encoded as one path segment', (tester) async {
      final repo = FakeStudentsAdminRepository(
        offerings: [adminOffering('o/1 x')],
      );
      final a = StudentsAdminApp(repo: repo);
      await a.pump(tester, '/students-admin/offerings');
      await tapVisible(tester, find.text('Enrolments'));
      expect(a.location, '/students-admin/offerings/o%2F1%20x/enrolments');
    });

    testWidgets('course text with markup is shown literally', (tester) async {
      final repo = FakeStudentsAdminRepository(
        offerings: [adminOffering('o1', title: '<b>x</b> & <script>')],
      );
      final a = StudentsAdminApp(repo: repo);
      await a.pump(tester, '/students-admin/offerings');
      expect(find.text('<b>x</b> & <script>'), findsOneWidget);
    });

    testWidgets('an empty list says so', (tester) async {
      final a = StudentsAdminApp();
      await a.pump(tester, '/students-admin/offerings');
      expect(find.text('There are no offerings yet.'), findsOneWidget);
    });

    testWidgets('a 403 shows a fixed message with Try again', (tester) async {
      final repo = FakeStudentsAdminRepository()
        ..offeringsFailure = const ForbiddenFailure();
      final a = StudentsAdminApp(repo: repo);
      await a.pump(tester, '/students-admin/offerings');
      expect(
        find.text('You do not have permission to do this.'),
        findsOneWidget,
      );
      repo.offeringsFailure = null;
      await tapVisible(tester, find.text('Try again'));
      expect(find.text('CS101'), findsNothing);
    });

    testWidgets('paging asks the next page', (tester) async {
      final repo = FakeStudentsAdminRepository(
        offerings: [
          for (var i = 0; i < 25; i++) adminOffering('o$i', code: 'C${i + 10}'),
        ],
      );
      final a = StudentsAdminApp(repo: repo);
      await a.pump(tester, '/students-admin/offerings');
      expect(find.text('Page 1 of 2 · 25 items'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Next page'));
      expect(repo.offeringCalls, ['1 20', '2 20']);
      expect(find.text('Page 2 of 2 · 25 items'), findsOneWidget);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow', (tester) async {
        final repo = FakeStudentsAdminRepository(
          offerings: [
            adminOffering('o1', title: 'A very long course title ' * 6),
          ],
        );
        final a = StudentsAdminApp(repo: repo);
        await a.pump(tester, '/students-admin/offerings', width: width);
        expect(tester.takeException(), isNull);
        expect(find.text('CS101'), findsOneWidget);
        expect(find.text('Enrolments'), findsOneWidget);
      });
    }

    testWidgets('has no content, submission or grade UI and only one way '
        'forward', (tester) async {
      for (final width in [360.0, 1280.0]) {
        final a = StudentsAdminApp(repo: _repo());
        await a.pump(tester, '/students-admin/offerings', width: width);
        _expectNoContentUi(tester, where: 'at $width');
      }
      // The menu (drawer) has no content link either.
      final a = StudentsAdminApp(repo: _repo());
      await a.pump(tester, '/students-admin/offerings', width: 360);
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      _expectNoContentUi(tester, where: 'in the drawer');
      expect(find.text('Offerings (enrolments)'), findsOneWidget);
    });
  });

  group('OfferingEnrolmentsPage', () {
    testWidgets('shows the header and every column, never an email', (
      tester,
    ) async {
      final a = StudentsAdminApp(repo: _repo());
      await a.pump(tester, _url);
      expect(find.text('CS101 · Intro to Security 1'), findsOneWidget);
      expect(find.text('2026/27 · Term 1'), findsOneWidget);
      for (final header in ['Student', 'University ID', 'Status', 'Enrolled']) {
        expect(find.text(header), findsOneWidget);
      }
      expect(find.text('Alice <b>x</b>'), findsOneWidget);
      expect(find.text('U1001'), findsOneWidget);
      expect(find.text('Bob Builder'), findsOneWidget);
      expect(find.text('–'), findsOneWidget);
      expect(
        find.text(formatDateTime(DateTime.utc(2026, 9, 3, 10, 30))),
        findsNWidgets(3),
      );
      expect(find.byType(StatusChip), findsNWidgets(3));
      expect(find.widgetWithText(StatusChip, 'Active'), findsOneWidget);
      expect(find.widgetWithText(StatusChip, 'Withdrawn'), findsOneWidget);
      expect(find.widgetWithText(StatusChip, 'Completed'), findsOneWidget);
      expect(find.textContaining('@'), findsNothing);
      expect(a.repo.enrolmentCalls.single.offeringId, 'o1');
      expect(a.repo.enrolmentCalls.single.status, isNull);
    });

    testWidgets('an unknown offering shows the not-found view and asks for '
        'no enrolments', (tester) async {
      final a = StudentsAdminApp(repo: _repo());
      await a.pump(tester, '/students-admin/offerings/zz/enrolments');
      expect(find.text(_notFound), findsOneWidget);
      expect(a.repo.enrolmentCalls, isEmpty);
      await tapVisible(tester, find.text('All offerings'));
      expect(a.location, '/students-admin/offerings');
    });

    testWidgets('an empty list says so', (tester) async {
      final repo = FakeStudentsAdminRepository(
        offerings: [adminOffering('o1')],
      );
      final a = StudentsAdminApp(repo: repo);
      await a.pump(tester, _url);
      expect(find.text('No enrolments to show.'), findsOneWidget);
    });

    testWidgets('a list error shows a fixed message', (tester) async {
      final repo = _repo()..enrolmentsFailure = const NotFoundFailure();
      final a = StudentsAdminApp(repo: repo);
      await a.pump(tester, _url);
      expect(find.text(_notFound), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('the status filter sends ?status= and starts at page 1', (
      tester,
    ) async {
      final a = StudentsAdminApp(repo: _repo());
      await a.pump(tester, _url);
      a.repo.enrolmentCalls.clear();
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Withdrawn'));
      expect(a.repo.enrolmentCalls.last.status, EnrolmentStatus.withdrawn);
      expect(a.repo.enrolmentCalls.last.page, 1);
      expect(find.text('Bob Builder'), findsOneWidget);
      expect(find.text('Alice <b>x</b>'), findsNothing);
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Completed'));
      expect(a.repo.enrolmentCalls.last.status, EnrolmentStatus.completed);
      expect(find.text('Cara Coder'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Active'));
      expect(a.repo.enrolmentCalls.last.status, EnrolmentStatus.active);
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'All'));
      expect(a.repo.enrolmentCalls.last.status, isNull);
      expect(find.text('Bob Builder'), findsOneWidget);
      // The filter text is always visible, not only a colour.
      final all = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'All'),
      );
      expect(all.selected, isTrue);
    });

    group('Change status', () {
      // The rows are Alice (active), Bob (withdrawn) and Cara (completed),
      // in that order: one "Change status" button per row.
      Finder menuAt(int row) => find.ancestor(
        of: find.text('Change status').at(row),
        matching: find.bySubtype<TextButton>(),
      );
      final alice = menuAt(0);
      final bob = menuAt(1);
      final cara = menuAt(2);

      testWidgets('an active row offers Withdrawn and Completed only', (
        tester,
      ) async {
        final a = StudentsAdminApp(repo: _repo());
        await a.pump(tester, _url);
        await tapVisible(tester, alice);
        expect(find.text('Move to Withdrawn'), findsOneWidget);
        expect(find.text('Move to Completed'), findsOneWidget);
        expect(find.text('Move to Active'), findsNothing);
      });

      testWidgets('a withdrawn row offers Active only', (tester) async {
        final a = StudentsAdminApp(repo: _repo());
        await a.pump(tester, _url);
        await tapVisible(tester, bob);
        expect(find.text('Move to Active'), findsOneWidget);
        expect(find.text('Move to Withdrawn'), findsNothing);
        expect(find.text('Move to Completed'), findsNothing);
      });

      testWidgets('a completed row has no available transition: a disabled '
          'button with a tooltip', (tester) async {
        final a = StudentsAdminApp(repo: _repo());
        await a.pump(tester, _url);
        final button = tester.widget<TextButton>(cara);
        expect(button.onPressed, isNull);
        expect(
          find.byTooltip('A completed enrolment cannot change.'),
          findsOneWidget,
        );
        // Tapping does nothing: no menu, no dialog, no request.
        await tester.tap(cara, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byType(MenuItemButton), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(a.repo.changed, isEmpty);
        expect(find.text('Move to Active'), findsNothing);
      });

      testWidgets('confirming sends {status} and reloads the list', (
        tester,
      ) async {
        final a = StudentsAdminApp(repo: _repo());
        await a.pump(tester, _url);
        await tapVisible(tester, alice);
        await tapVisible(tester, find.text('Move to Withdrawn'));
        // The dialog names the person and the move, as plain text.
        expect(find.text('Change status?'), findsOneWidget);
        expect(
          find.text('Change Alice <b>x</b> from Active to Withdrawn?'),
          findsOneWidget,
        );
        expect(a.repo.changed, isEmpty);
        await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
        await tester.pumpAndSettle();
        expect(a.repo.changed.single, ('e1', EnrolmentStatus.withdrawn));
        expect(find.text('Status changed.'), findsOneWidget);
        // The list reloaded: the row now has the new status.
        expect(find.widgetWithText(StatusChip, 'Active'), findsNothing);
        expect(find.widgetWithText(StatusChip, 'Withdrawn'), findsNWidgets(2));
        expect(a.repo.enrolmentCalls, hasLength(2));
      });

      testWidgets('moving to Completed warns that it is final', (tester) async {
        final a = StudentsAdminApp(repo: _repo());
        await a.pump(tester, _url);
        await tapVisible(tester, alice);
        await tapVisible(tester, find.text('Move to Completed'));
        expect(
          find.textContaining('A completed enrolment cannot be changed again.'),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
        await tester.pumpAndSettle();
        expect(a.repo.changed.single, ('e1', EnrolmentStatus.completed));
        // That row is now locked.
        final button = tester.widget<TextButton>(alice);
        expect(button.onPressed, isNull);
      });

      testWidgets('Cancel sends nothing', (tester) async {
        final a = StudentsAdminApp(repo: _repo());
        await a.pump(tester, _url);
        await tapVisible(tester, bob);
        await tapVisible(tester, find.text('Move to Active'));
        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
        await tester.pumpAndSettle();
        expect(a.repo.changed, isEmpty);
        expect(find.byType(AlertDialog), findsNothing);
      });

      for (final (code, message) in [
        ('enrolment.invalid_transition', 'This status change is not allowed.'),
        (
          'enrolment.self_grading',
          'This person is staff on this offering and cannot be enrolled.',
        ),
        (
          'enrolment.student_not_eligible',
          'This student is not eligible (inactive or no longer a student).',
        ),
      ]) {
        testWidgets('409 $code shows its fixed message', (tester) async {
          final repo = _repo()..changeFailure = ConflictFailure(code: code);
          final a = StudentsAdminApp(repo: repo);
          await a.pump(tester, _url);
          await tapVisible(tester, bob);
          await tapVisible(tester, find.text('Move to Active'));
          await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
          await tester.pumpAndSettle();
          expect(find.text(message), findsOneWidget);
          expect(find.text('Status changed.'), findsNothing);
          // The row reloads (it may be out of date).
          expect(repo.enrolmentCalls.length, greaterThanOrEqualTo(2));
        });
      }

      testWidgets('a 404 shows the not-found message', (tester) async {
        final repo = _repo()..changeFailure = const NotFoundFailure();
        final a = StudentsAdminApp(repo: repo);
        await a.pump(tester, _url);
        await tapVisible(tester, bob);
        await tapVisible(tester, find.text('Move to Active'));
        await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
        await tester.pumpAndSettle();
        expect(find.text(_notFound), findsOneWidget);
      });

      testWidgets('the menus wait while a change runs', (tester) async {
        final gate = Completer<void>();
        final repo = _repo()..gate = gate.future;
        final a = StudentsAdminApp(repo: repo);
        await a.pump(tester, _url);
        await tapVisible(tester, bob);
        await tapVisible(tester, find.text('Move to Active'));
        await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
        await tester.pump();
        await tester.pump();
        final button = tester.widget<TextButton>(alice);
        expect(button.onPressed, isNull);
        expect(repo.changed, hasLength(1));
        gate.complete();
        await tester.pumpAndSettle();
        final after = tester.widget<TextButton>(alice);
        expect(after.onPressed, isNotNull);
      });

      testWidgets('in the card layout the menu is in each card', (
        tester,
      ) async {
        final a = StudentsAdminApp(repo: _repo());
        await a.pump(tester, _url, width: 360);
        expect(tester.takeException(), isNull);
        expect(find.text('Change status'), findsNWidgets(3));
        await tapVisible(tester, find.text('Change status').first);
        expect(find.text('Move to Withdrawn'), findsOneWidget);
      });
    });

    group('Enrol a student', () {
      Future<StudentsAdminApp> open(
        WidgetTester tester, [
        FakeStudentsAdminRepository? repo,
      ]) async {
        final a = StudentsAdminApp(repo: repo ?? _repo());
        await a.pump(tester, _url);
        await tapVisible(tester, find.text('Enrol a student'));
        return a;
      }

      testWidgets('lists name and university id only, then searches '
          '(debounced), picks and enrols', (tester) async {
        final a = await open(tester);
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Alice Adams'), findsOneWidget);
        expect(find.text('A1'), findsOneWidget);
        expect(find.text('Bob <i>Brown</i>'), findsOneWidget);
        expect(a.repo.searches.single.query, isNull);
        a.repo.searches.clear();
        final field = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        );
        await tester.enterText(field, 'a');
        await tester.enterText(field, 'ala');
        await tester.pump(const Duration(milliseconds: 100));
        expect(a.repo.searches, isEmpty);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(a.repo.searches.single.query, 'ala');
        expect(find.text('Alan Turing'), findsOneWidget);
        expect(find.text('Alice Adams'), findsNothing);
        await tester.tap(find.text('Alan Turing'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.check_circle), findsOneWidget);
        await tester.tap(dialogButton('Enrol'));
        await tester.pumpAndSettle();
        expect(a.repo.enrolled.single, ('o1', 'p2'));
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Student enrolled.'), findsOneWidget);
        // The list reloaded with the new student.
        expect(find.text('Alan Turing'), findsOneWidget);
      });

      testWidgets('the search field is limited to 100 characters', (
        tester,
      ) async {
        await open(tester);
        final field = tester.widget<TextField>(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          ),
        );
        expect(field.maxLength, 100);
      });

      testWidgets('a control character is refused with a message and no '
          'request', (tester) async {
        final a = await open(tester);
        a.repo.searches.clear();
        final field = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        );
        await tester.enterText(field, 'al\u0007ice');
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();
        expect(
          find.text('The search text must not contain control characters.'),
          findsOneWidget,
        );
        expect(a.repo.searches, isEmpty);
        await tester.enterText(field, 'alice');
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();
        expect(
          find.text('The search text must not contain control characters.'),
          findsNothing,
        );
        expect(a.repo.searches.single.query, 'alice');
      });

      testWidgets('Enrol with nobody picked asks to choose', (tester) async {
        final a = await open(tester);
        await tester.tap(dialogButton('Enrol'));
        await tester.pumpAndSettle();
        expect(find.text('Choose a student from the list.'), findsOneWidget);
        expect(a.repo.enrolled, isEmpty);
      });

      for (final (failure, message) in <(Failure, String)>[
        (
          const NotFoundFailure(code: 'student.target_not_found'),
          'This person cannot be enrolled.',
        ),
        (
          const ConflictFailure(code: 'enrolment.self_grading'),
          'This person is staff on this offering and cannot be enrolled.',
        ),
        (
          const ConflictFailure(code: 'enrolment.exists'),
          'This student already has an enrolment on this offering (any '
              'status).',
        ),
        (const NotFoundFailure(), _notFound),
      ]) {
        testWidgets('$failure shows "$message" in the dialog', (tester) async {
          final repo = _repo()..enrolFailure = failure;
          final a = await open(tester, repo);
          await tester.tap(find.text('Alice Adams'));
          await tester.pumpAndSettle();
          await tester.tap(dialogButton('Enrol'));
          await tester.pumpAndSettle();
          expect(find.text(message), findsOneWidget);
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(a.repo.enrolled, hasLength(1));
        });
      }

      testWidgets('Enrol is disabled while the request runs', (tester) async {
        final gate = Completer<void>();
        final repo = _repo()..gate = gate.future;
        final a = await open(tester, repo);
        await tester.tap(find.text('Alice Adams'));
        await tester.pumpAndSettle();
        await tester.tap(dialogButton('Enrol'));
        await tester.pump();
        await tester.pump();
        final busy = tester.widget<FilledButton>(dialogButton('Enrolling…'));
        expect(busy.onPressed, isNull);
        expect(a.repo.enrolled, hasLength(1));
        gate.complete();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(a.repo.enrolled, hasLength(1));
      });

      testWidgets('a failed lookup shows a fixed message', (tester) async {
        final repo = _repo()..searchFailure = const ForbiddenFailure();
        await open(tester, repo);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('You do not have permission to do this.'),
          ),
          findsOneWidget,
        );
      });
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow', (tester) async {
        final repo = FakeStudentsAdminRepository(
          offerings: [adminOffering('o1', title: 'A very long title ' * 8)],
          enrolments: [enrolment('e1', name: 'A very long student name ' * 5)],
        );
        final a = StudentsAdminApp(repo: repo);
        await a.pump(tester, _url, width: width);
        expect(tester.takeException(), isNull);
        expect(find.text('Enrol a student'), findsOneWidget);
      });
    }

    testWidgets('has no content, submission or grade UI, also with a menu '
        'and a dialog open', (tester) async {
      for (final width in [360.0, 1280.0]) {
        final a = StudentsAdminApp(repo: _repo());
        await a.pump(tester, _url, width: width);
        _expectNoContentUi(tester, where: 'at $width');
        await tapVisible(tester, find.text('Change status').first);
        _expectNoContentUi(tester, where: 'with the menu open');
        await tester.tapAt(const Offset(2, 2));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Enrol a student'));
        _expectNoContentUi(tester, where: 'with the dialog open');
      }
    });

    testWidgets('no button leaves the Students Admin area', (tester) async {
      final a = StudentsAdminApp(repo: _repo());
      await a.pump(tester, _url);
      await tapVisible(tester, find.text('All offerings'));
      expect(a.location, '/students-admin/offerings');
    });
  });

  group('the feature never links to content', () {
    test('the menu of a Students Admin has no content link', () {
      final items = navItemsFor(
        makeUser(global: const {Role.studentsAdmin}),
        Role.studentsAdmin,
      );
      expect(items.map((i) => i.location), [
        Routes.enrolments,
        Routes.studentAccounts,
        // Global announcements and account pages, allowed for every role.
        Routes.announcements,
        Routes.account,
        Routes.guidance,
      ]);
    });

    test('the source has no route to materials, assignments, submissions, '
        'grades or offering announcements', () {
      final files = Directory('lib/features/students_admin')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
          .where((f) => !f.path.endsWith('.freezed.dart'));
      expect(files, isNotEmpty);
      // Only these `Routes.` members may be used.
      const allowed = {
        'Routes.enrolments',
        'Routes.offeringEnrolments',
        // The student accounts: the System Admin's user screens, on the
        // Students Admin's own routes (no content link either).
        'Routes.studentAccounts',
        'Routes.studentAccountPattern',
      };
      for (final file in files) {
        final source = file.readAsStringSync();
        for (final match in RegExp(r'Routes\.\w+').allMatches(source)) {
          final name = match.group(0)!;
          if (name == 'Routes.offeringEnrolmentsPattern') continue;
          expect(
            allowed.contains(name),
            isTrue,
            reason: '$name used in ${file.path}',
          );
        }
        expect(source.contains("'/offerings/"), isFalse, reason: file.path);
        expect(source.contains('/student/'), isFalse, reason: file.path);
        expect(source.contains('/director/'), isFalse, reason: file.path);
      }
    });
  });
}
