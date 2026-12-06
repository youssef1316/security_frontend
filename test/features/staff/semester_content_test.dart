import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/features/assignments/domain/entities/assignment.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:frontend/features/courses/domain/entities/offering_summary.dart';
import 'package:frontend/features/courses/presentation/widgets/date_time_field.dart';

import '../director/director_support.dart' show directorOf;
import '../student_support.dart';
import 'staff_support.dart';

StudentApp _staff({
  AppUser? user,
  FakeMaterialRepository? materials,
  FakeAssignmentRepository? assignments,
  List<String> roles = const ['Lecturer'],
}) => StudentApp(
  user: user ?? lecturerOf('o1'),
  now: DateTime.utc(2026, 11, 22, 12),
  offerings: staffOfferings(roles: roles),
  materials: materials,
  assignments: assignments,
);

StudentApp _student({
  FakeMaterialRepository? materials,
  FakeAssignmentRepository? assignments,
  OfferingSummary? offeringSummary,
}) => StudentApp(
  user: studentUser(),
  now: DateTime.utc(2026, 11, 22, 12),
  offerings: FakeOfferingRepository(
    student: [offeringSummary ?? offering('o1')],
  ),
  materials: materials,
  assignments: assignments,
);

/// The y position of a widget, to check the order on the page.
double _top(WidgetTester tester, Finder f) => tester.getTopLeft(f).dy;

/// Picks a date and a time in the two pickers by accepting their defaults.
Future<void> pickDateTime(WidgetTester tester, Finder field) async {
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _selectWeek(WidgetTester tester, Key key, String label) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  group('weeks grid and week pages (materials)', () {
    final materials = [
      material('m1', title: 'General slides'),
      material('m2', title: 'Week three notes', week: 3),
      material('m3', title: 'Week one intro', week: 1),
      material('m4', title: 'Week three lab', week: 3, isHidden: true),
    ];

    Finder card(Object week) => find.byKey(ValueKey('week-card-$week'));
    Finder inCard(Object week, String text) =>
        find.descendant(of: card(week), matching: find.text(text));

    testWidgets('the grid has Week 1 to 12, then General, with counts', (
      tester,
    ) async {
      final a = _staff(materials: FakeMaterialRepository(materials));
      await a.pump(tester, '/offerings/o1/weeks');
      for (var w = 1; w <= 12; w++) {
        expect(card(w), findsOneWidget, reason: 'Week $w');
      }
      expect(card('general'), findsOneWidget);
      expect(inCard(1, '1 material'), findsOneWidget);
      expect(inCard(3, '2 materials'), findsOneWidget);
      expect(inCard(2, 'Nothing here yet'), findsOneWidget);
      expect(inCard('general', '1 material'), findsOneWidget);
      // Cards are in week order, General last.
      expect(_top(tester, card(1)), lessThanOrEqualTo(_top(tester, card(12))));
      expect(
        _top(tester, card(12)),
        lessThanOrEqualTo(_top(tester, card('general'))),
      );
    });

    testWidgets('a card opens its week with only that week\'s materials', (
      tester,
    ) async {
      final a = _staff(materials: FakeMaterialRepository(materials));
      await a.pump(tester, '/offerings/o1/weeks');
      await tapVisible(tester, card(3));
      expect(a.location, '/offerings/o1/weeks/3');
      expect(find.text('Week three notes'), findsOneWidget);
      expect(find.text('Week three lab'), findsOneWidget);
      expect(find.text('Week one intro'), findsNothing);
      expect(find.text('General slides'), findsNothing);
      await tapVisible(tester, find.text('Back to weeks'));
      expect(a.location, '/offerings/o1/weeks');
    });

    testWidgets('staff see Hidden / Visible chips and a Hide / Show action', (
      tester,
    ) async {
      final a = _staff(materials: FakeMaterialRepository(materials));
      await a.pump(tester, '/offerings/o1/weeks/3');
      expect(find.text('Hidden'), findsOneWidget);
      expect(find.text('Visible'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Hide'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Show'), findsOneWidget);
      // Staff still see the SHA-256 column.
      expect(find.text('SHA-256'), findsOneWidget);
    });

    testWidgets('Hide sends {hidden: true} and the row turns Hidden', (
      tester,
    ) async {
      final repo = FakeMaterialRepository([
        material('m1', title: 'Slides', week: 2),
      ]);
      final a = _staff(materials: repo);
      await a.pump(tester, '/offerings/o1/weeks/2');
      expect(find.text('Visible'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Hide'));
      expect(repo.visibility, [('m1', true)]);
      expect(find.text('Material hidden from students.'), findsOneWidget);
      expect(find.text('Hidden'), findsOneWidget);
      expect(find.text('Visible'), findsNothing);
      // And back again.
      await tapVisible(tester, find.widgetWithText(TextButton, 'Show'));
      expect(repo.visibility.last, ('m1', false));
      expect(find.text('Visible'), findsOneWidget);
      expect(find.text('Hidden'), findsNothing);
    });

    testWidgets('a failed Hide shows a fixed message and changes nothing', (
      tester,
    ) async {
      final repo = FakeMaterialRepository([material('m1')])
        ..visibilityResult = const Err(ForbiddenFailure());
      final a = _staff(materials: repo);
      await a.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.widgetWithText(TextButton, 'Hide'));
      expect(
        find.text('You do not have permission to do this.'),
        findsOneWidget,
      );
      expect(find.text('Material hidden from students.'), findsNothing);
      expect(find.text('Visible'), findsOneWidget);
    });

    testWidgets('a student sees the week content but no visibility control', (
      tester,
    ) async {
      final a = _student(
        materials: FakeMaterialRepository([
          material('m2', title: 'Week three notes', week: 3),
          material('m1', title: 'General slides'),
        ]),
      );
      await a.pump(tester, '/offerings/o1/weeks');
      expect(inCard(3, '1 material'), findsOneWidget);
      expect(card('general'), findsOneWidget);
      await tapVisible(tester, card(3));
      expect(find.text('Week three notes'), findsOneWidget);
      expect(find.text('Upload material'), findsNothing);
      expect(find.text('SHA-256'), findsNothing);
      expect(find.text('Hidden'), findsNothing);
      expect(find.text('Visible'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Hide'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Show'), findsNothing);
      expect(find.byIcon(Icons.visibility_off), findsNothing);
    });

    testWidgets('a student gets no General card when nothing is in it', (
      tester,
    ) async {
      final a = _student(
        materials: FakeMaterialRepository([
          material('m2', title: 'Week three notes', week: 3),
        ]),
      );
      await a.pump(tester, '/offerings/o1/weeks');
      expect(card(3), findsOneWidget);
      expect(card('general'), findsNothing);
    });

    testWidgets('a week that does not exist says so', (tester) async {
      final a = _staff(materials: FakeMaterialRepository(materials));
      await a.pump(tester, '/offerings/o1/weeks/13');
      expect(find.text('This week does not exist.'), findsOneWidget);
      expect(find.text('Upload material'), findsNothing);
      await a.pump(tester, '/offerings/o1/weeks/abc');
      expect(find.text('This week does not exist.'), findsOneWidget);
    });

    testWidgets('the old materials address opens the weeks', (tester) async {
      final a = _staff(materials: FakeMaterialRepository(materials));
      await a.pump(tester, '/offerings/o1/materials');
      expect(a.location, '/offerings/o1/weeks');
    });

    testWidgets('a Course Director never gets a material list', (tester) async {
      final repo = FakeMaterialRepository([material('m1')]);
      final a = StudentApp(
        user: directorOf('o1'),
        offerings: FakeOfferingRepository(directed: [offering('o1')]),
        materials: repo,
      );
      await a.pump(tester, '/offerings/o1/weeks');
      expect(card(1), findsNothing);
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('Slides'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Hide'), findsNothing);
      expect(repo.offeringIds, isEmpty);
    });

    testWidgets('an empty week says there are no materials', (tester) async {
      final a = _staff(materials: FakeMaterialRepository([]));
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('No materials in this week.'), findsOneWidget);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow', (tester) async {
        final a = _staff(materials: FakeMaterialRepository(materials));
        await a.pump(tester, '/offerings/o1/weeks', width: width);
        expect(tester.takeException(), isNull);
        await a.pump(tester, '/offerings/o1/weeks/3', width: width);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('material upload: hide and week', () {
    Future<FakeMaterialRepository> open(WidgetTester tester) async {
      final repo = FakeMaterialRepository([]);
      final a = _staff(materials: repo);
      await a.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.text('Upload material'));
      return repo;
    }

    testWidgets('the form has a hide switch (off) and a week picker', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Hide from students'), findsOneWidget);
      expect(
        tester
            .widget<SwitchListTile>(
              find.byKey(const ValueKey('material-hidden')),
            )
            .value,
        isFalse,
      );
      expect(find.text('Week (optional)'), findsOneWidget);
      expect(find.text('General (no week)'), findsOneWidget);
    });

    testWidgets('the default upload is visible, with no week', (tester) async {
      final repo = await open(tester);
      pickFile(tester, 'a.pdf');
      await tester.pump();
      await tester.tap(dialogButton('Upload'));
      await tester.pumpAndSettle();
      expect(repo.uploads.single.hidden, isFalse);
      expect(repo.uploads.single.week, isNull);
    });

    testWidgets('hidden and the chosen week are sent with the upload', (
      tester,
    ) async {
      final repo = await open(tester);
      await tester.tap(find.byKey(const ValueKey('material-hidden')));
      await tester.pumpAndSettle();
      await _selectWeek(tester, const ValueKey('material-week'), 'Week 4');
      pickFile(tester, 'a.pdf');
      await tester.pump();
      await tester.tap(dialogButton('Upload'));
      await tester.pumpAndSettle();
      expect(repo.uploads.single.hidden, isTrue);
      expect(repo.uploads.single.week, 4);
    });

    testWidgets('from a week page that week is already chosen', (tester) async {
      final repo = FakeMaterialRepository([]);
      final a = _staff(materials: repo);
      await a.pump(tester, '/offerings/o1/weeks/5');
      await tapVisible(tester, find.text('Upload material'));
      pickFile(tester, 'a.pdf');
      await tester.pump();
      await tester.tap(dialogButton('Upload'));
      await tester.pumpAndSettle();
      expect(repo.uploads.single.week, 5);
    });
  });

  group('assignments in the weeks with a Graded badge', () {
    final list = [
      assignment('a1', title: 'General task'),
      assignment('a2', title: 'Quiz', week: 2, isGraded: true, weight: 20),
      assignment('a3', title: 'Lab', week: 2),
      assignment('a4', title: 'Final', week: 12, isGraded: true, weight: 12.5),
    ];

    Finder card(Object week) => find.byKey(ValueKey('week-card-$week'));

    testWidgets('each card counts its assignments; a week page lists them '
        'with Graded and Ungraded badges', (tester) async {
      final a = _student(assignments: FakeAssignmentRepository(list));
      await a.pump(tester, '/offerings/o1/weeks');
      expect(
        find.descendant(of: card(2), matching: find.text('2 assignments')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card(12), matching: find.text('1 assignment')),
        findsOneWidget,
      );
      await tapVisible(tester, card(2));
      expect(find.text('Quiz'), findsOneWidget);
      expect(find.text('Lab'), findsOneWidget);
      expect(find.text('Graded 20%'), findsOneWidget);
      expect(find.text('Ungraded'), findsOneWidget);
      expect(find.text('Final'), findsNothing);
      expect(find.text('General task'), findsNothing);

      await a.pump(tester, '/offerings/o1/weeks/12');
      expect(find.text('Graded 12.5%'), findsOneWidget);
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('General task'), findsOneWidget);
    });

    testWidgets('Back on an assignment returns to its week', (tester) async {
      final a = _student(assignments: FakeAssignmentRepository(list));
      await a.pump(tester, '/offerings/o1/assignments/a2');
      await tapVisible(tester, find.text('Back to week'));
      expect(a.location, '/offerings/o1/weeks/2');
    });

    testWidgets('the old assignments address opens the weeks', (tester) async {
      final a = _student(assignments: FakeAssignmentRepository(list));
      await a.pump(tester, '/offerings/o1/assignments');
      expect(a.location, '/offerings/o1/weeks');
    });

    testWidgets('the detail page shows the badge and the week', (tester) async {
      final a = _student(assignments: FakeAssignmentRepository(list));
      await a.pump(tester, '/offerings/o1/assignments/a2');
      expect(find.text('Graded 20%'), findsOneWidget);
      expect(find.text('Week 2'), findsOneWidget);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow', (tester) async {
        final a = _staff(assignments: FakeAssignmentRepository(list));
        await a.pump(tester, '/offerings/o1/weeks/2', width: width);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('assignment form: graded, weight and week', () {
    final due = DateTime.utc(2026, 12, 1, 12);
    List<Assignment> others() => [
      assignment('a1', title: 'Essay', dueAt: due, isGraded: true, weight: 40),
      assignment('a2', title: 'Lab', dueAt: due, isGraded: true, weight: 25),
      assignment('a3', title: 'Reading', dueAt: due),
    ];

    Future<FakeAssignmentRepository> open(WidgetTester tester) async {
      final repo = FakeAssignmentRepository(others());
      final a = _staff(assignments: repo);
      await a.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.text('New assignment'));
      return repo;
    }

    Future<void> fillBasics(WidgetTester tester) async {
      await tester.enterText(field('Title'), 'Project');
      await tester.enterText(field('Maximum mark'), '50');
      await pickDateTime(tester, find.byType(DateTimeField));
    }

    Future<void> switchGraded(WidgetTester tester) async {
      await tester.ensureVisible(
        find.byKey(const ValueKey('assignment-graded')),
      );
      await tester.tap(find.byKey(const ValueKey('assignment-graded')));
      await tester.pumpAndSettle();
    }

    testWidgets('the weight field only shows when Graded is on', (
      tester,
    ) async {
      await open(tester);
      expect(find.byKey(const ValueKey('assignment-weight')), findsNothing);
      await switchGraded(tester);
      expect(find.byKey(const ValueKey('assignment-weight')), findsOneWidget);
    });

    testWidgets('it shows "x% of 100% used" by the other graded ones', (
      tester,
    ) async {
      await open(tester);
      await switchGraded(tester);
      expect(
        find.text(
          '65% of 100% used by the other graded assignments. 35% left.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a weight above what is left is refused before sending', (
      tester,
    ) async {
      final repo = await open(tester);
      await fillBasics(tester);
      await switchGraded(tester);
      await tester.enterText(field('Weight (%)'), '36');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Only 35% is left'), findsOneWidget);
      expect(repo.created, isEmpty);
      // Exactly what is left is fine.
      await tester.enterText(field('Weight (%)'), '35');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(repo.created.single.isGraded, isTrue);
      expect(repo.created.single.weightPercent, 35);
    });

    testWidgets('a graded assignment with a week is sent whole', (
      tester,
    ) async {
      final repo = await open(tester);
      await fillBasics(tester);
      await switchGraded(tester);
      await tester.enterText(field('Weight (%)'), '10.5');
      await _selectWeek(tester, const ValueKey('assignment-week'), 'Week 7');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      final input = repo.created.single;
      expect(input.isGraded, isTrue);
      expect(input.weightPercent, 10.5);
      expect(input.weekNumber, 7);
      expect(find.text('Assignment created.'), findsOneWidget);
    });

    testWidgets('from a week page a new assignment gets that week', (
      tester,
    ) async {
      final repo = FakeAssignmentRepository(others());
      final a = _staff(assignments: repo);
      await a.pump(tester, '/offerings/o1/weeks/4');
      await tapVisible(tester, find.text('New assignment'));
      await fillBasics(tester);
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(repo.created.single.weekNumber, 4);
    });

    testWidgets('an ungraded assignment sends no weight and no week', (
      tester,
    ) async {
      final repo = await open(tester);
      await fillBasics(tester);
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      final input = repo.created.single;
      expect(input.isGraded, isFalse);
      expect(input.weightPercent, isNull);
      expect(input.weekNumber, isNull);
    });

    testWidgets('a graded one needs a weight', (tester) async {
      final repo = await open(tester);
      await fillBasics(tester);
      await switchGraded(tester);
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a number'), findsOneWidget);
      expect(repo.created, isEmpty);
    });

    testWidgets('422 weight_exceeds_total shows under the weight field', (
      tester,
    ) async {
      final repo = await open(tester);
      // The list could be stale: the server is the judge.
      repo.saveFailure = const ValidationFailure(
        {},
        code: 'assignment.weight_exceeds_total',
      );
      await fillBasics(tester);
      await switchGraded(tester);
      await tester.enterText(field('Weight (%)'), '30');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'The graded weights of this offering would be more than 100%.',
        ),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('editing leaves the assignment out of the used weight', (
      tester,
    ) async {
      final repo = FakeAssignmentRepository(others());
      final a = _staff(assignments: repo);
      await a.pump(tester, '/offerings/o1/assignments/a1');
      await tapVisible(tester, find.text('Edit'));
      // a1 (40%) is being edited: only a2 (25%) is "used by the others".
      expect(
        find.text(
          '25% of 100% used by the other graded assignments. 75% left.',
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<TextFormField>(field('Weight (%)')).controller?.text,
        '40',
      );
    });

    testWidgets('409 after grades were published gives a clear message', (
      tester,
    ) async {
      final repo = FakeAssignmentRepository(others());
      final a = _staff(assignments: repo);
      await a.pump(tester, '/offerings/o1/assignments/a1');
      await tapVisible(tester, find.text('Edit'));
      repo.saveFailure = const ConflictFailure();
      await tester.enterText(field('Weight (%)'), '30');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Grades of this assignment are already published, so Graded and '
          'Weight can no longer be changed.',
        ),
        findsOneWidget,
      );
    });
  });

  group('the offering header (student view)', () {
    OfferingSummary summary({bool completed = false}) => OfferingSummary(
      offeringId: 'o1',
      courseId: 'c1',
      courseCode: 'CS101',
      courseTitle: 'Intro to Security',
      academicYear: '2026/27',
      term: 'Semester 1',
      startDate: DateTime.utc(2026, 9, 15),
      endDate: DateTime.utc(2026, 12, 15),
      passingGrade: 60,
      weeks: [
        for (var i = 0; i < 12; i++)
          OfferingWeek(
            number: i + 1,
            startDate: DateTime.utc(2026, 9, 15 + i * 7),
            endDate: DateTime.utc(2026, 9, 21 + i * 7),
          ),
      ],
      readOnly: completed,
      enrolmentStatus: completed ? 'Completed' : 'Active',
    );

    testWidgets('shows the passing grade, the status and the week dates', (
      tester,
    ) async {
      final a = _student(offeringSummary: summary());
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('Passing grade: 60%'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Completed'), findsNothing);
      // The week dates are on the week cards.
      await a.pump(tester, '/offerings/o1/weeks');
      expect(find.text('15 Sep 2026 – 21 Sep 2026'), findsOneWidget);
      expect(find.text('22 Sep 2026 – 28 Sep 2026'), findsOneWidget);
      // "Today" (22 Nov 2026) is in week 10, which is marked.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('week-card-10')),
          matching: find.text('This week'),
        ),
        findsOneWidget,
      );
      expect(find.text('This week'), findsOneWidget);
    });

    testWidgets('a completed enrolment shows Completed', (tester) async {
      final a = _student(offeringSummary: summary(completed: true));
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('Active'), findsNothing);
      expect(find.text('Read-only'), findsOneWidget);
    });

    testWidgets('My courses lists the passing grade and Completed', (
      tester,
    ) async {
      final a = StudentApp(
        offerings: FakeOfferingRepository(
          student: [
            offering('o1', passingGrade: 55),
            offering('o2', code: 'CS202', readOnly: true, passingGrade: 70),
          ],
        ),
      );
      await a.pump(tester, '/student/courses');
      expect(find.text('55%'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
    });

    testWidgets('staff see the passing grade but no enrolment status', (
      tester,
    ) async {
      final a = _staff();
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('Passing grade: 50%'), findsOneWidget);
      expect(find.text('Active'), findsNothing);
      expect(find.text('Completed'), findsNothing);
    });
  });
}
