import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/ui/widgets/status_chip.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:frontend/features/gradebook/domain/entities/gradebook.dart';
import 'package:frontend/features/gradebook/presentation/viewmodels/gradebook_view_model.dart';
import 'package:frontend/features/gradebook/presentation/widgets/gradebook_table.dart';

import '../director/director_support.dart' show directorOf;
import '../staff/staff_support.dart';
import '../student_support.dart';

const _url = '/offerings/o1/gradebook';

GradebookAssignment _assignment(
  String id,
  String title, {
  double max = 100,
  double? weight = 30,
}) => GradebookAssignment(
  id: id,
  title: title,
  maxMark: max,
  isGraded: weight != null,
  weightPercent: weight,
  dueAt: DateTime.utc(2026, 11, 1),
);

GradebookStudent _student(
  String id,
  String name,
  List<(String, GradebookCellState, double?)> cells, {
  double? overall,
  bool provisional = false,
  GradebookResult? result,
}) => GradebookStudent(
  studentId: id,
  displayName: name,
  cells: [
    for (final (assignmentId, state, mark) in cells)
      GradebookCell(assignmentId: assignmentId, state: state, mark: mark),
  ],
  overallPercent: overall,
  isProvisional: provisional,
  result: result,
);

FakeGradebookRepository _fake() => FakeGradebookRepository(
  assignments: [
    _assignment('a1', 'Essay'),
    _assignment('a2', 'Lab report', max: 20, weight: 20),
    _assignment('a3', 'Reading quiz', max: 10, weight: null),
  ],
  students: [
    _student(
      's1',
      'Alice Student',
      [
        ('a1', GradebookCellState.published, 72.5),
        ('a2', GradebookCellState.draft, 15),
        ('a3', GradebookCellState.notDue, null),
      ],
      overall: 68.4,
      provisional: true,
      result: GradebookResult.pass,
    ),
    _student(
      's2',
      'Bob Student',
      [
        ('a1', GradebookCellState.missing, null),
        ('a2', GradebookCellState.awaitingGrade, null),
        ('a3', GradebookCellState.unknown, null),
      ],
      overall: 12,
      result: GradebookResult.fail,
    ),
    _student('s3', 'Cy Student', [
      ('a1', GradebookCellState.notDue, null),
      ('a2', GradebookCellState.notDue, null),
      ('a3', GradebookCellState.notDue, null),
    ]),
  ],
);

StudentApp _ta(FakeGradebookRepository repo, {AppUser? user}) => StudentApp(
  user: user ?? taOf('o1'),
  offerings: FakeOfferingRepository(
    staff: [
      offering('o1', roles: const ['TA']),
    ],
  ),
  gradebook: repo,
);

StudentApp _lecturer(FakeGradebookRepository repo) => StudentApp(
  user: lecturerOf('o1'),
  offerings: FakeOfferingRepository(
    staff: [
      offering('o1', roles: const ['Lecturer']),
    ],
  ),
  gradebook: repo,
);

StudentApp _director(FakeGradebookRepository repo) => StudentApp(
  user: directorOf('o1'),
  offerings: FakeOfferingRepository(directed: [offering('o1')]),
  gradebook: repo,
);

StudentApp _student1(FakeGradebookRepository repo) => StudentApp(
  offerings: FakeOfferingRepository(student: [offering('o1')]),
  gradebook: repo,
);

Finder _tab(String label) => find.widgetWithText(Tab, label);

List<String> _tabLabels(WidgetTester tester) => [
  for (final t in tester.widgetList<Tab>(find.byType(Tab))) t.text!,
];

void main() {
  group('the Gradebook tab', () {
    testWidgets('a TA sees Weeks, Announcements, Gradebook in that order', (
      tester,
    ) async {
      final repo = _fake();
      await _ta(repo).pump(tester, '/offerings/o1/weeks');
      expect(_tabLabels(tester), ['Weeks', 'Announcements', 'Gradebook']);
    });

    testWidgets('a Lecturer sees it too and the tab opens the gradebook', (
      tester,
    ) async {
      final repo = _fake();
      final app = _lecturer(repo);
      await app.pump(tester, '/offerings/o1/weeks');
      expect(_tabLabels(tester), ['Weeks', 'Announcements', 'Gradebook']);
      await tapVisible(tester, _tab('Gradebook'));
      expect(app.location, _url);
      expect(find.text('Alice Student'), findsOneWidget);
      // The tab bar follows the route.
      await tapVisible(tester, _tab('Weeks'));
      expect(app.location, '/offerings/o1/weeks');
    });

    testWidgets('the Course Director sees Assignments, Staff, Gradebook', (
      tester,
    ) async {
      final app = _director(_fake());
      await app.pump(tester, '/director/offerings/o1/assignments');
      expect(_tabLabels(tester), ['Assignments', 'Staff', 'Gradebook']);
      await tapVisible(tester, _tab('Gradebook'));
      expect(app.location, _url);
      expect(find.text('Alice Student'), findsOneWidget);
      expect(_tabLabels(tester), ['Assignments', 'Staff', 'Gradebook']);
    });

    testWidgets('a student sees no Gradebook tab', (tester) async {
      await _student1(_fake()).pump(tester, '/offerings/o1/weeks');
      expect(_tabLabels(tester), ['Weeks', 'Announcements']);
      expect(_tab('Gradebook'), findsNothing);
    });

    testWidgets('a student on the route gets the note and no request', (
      tester,
    ) async {
      final repo = _fake();
      await _student1(repo).pump(tester, _url);
      expect(
        find.text(
          'This page is only for the staff and the Course Director of this '
          'offering.',
        ),
        findsOneWidget,
      );
      expect(find.byType(Tab), findsNothing);
      expect(find.text('Alice Student'), findsNothing);
      expect(repo.calls, isEmpty);
    });
  });

  group('GradebookPage', () {
    testWidgets('shows the assignment headers and the passing grade', (
      tester,
    ) async {
      final repo = _fake()..passingGrade = 55;
      await _ta(repo).pump(tester, _url);
      expect(repo.calls, ['o1 1 25']);
      expect(find.text('Essay'), findsOneWidget);
      expect(find.text('Lab report'), findsOneWidget);
      expect(find.text('Reading quiz'), findsOneWidget);
      expect(find.text('30% weight'), findsOneWidget);
      expect(find.text('20% weight'), findsOneWidget);
      expect(find.text('Ungraded'), findsOneWidget);
      expect(find.text('Max 100'), findsOneWidget);
      expect(find.text('Max 20'), findsOneWidget);
      expect(find.text('Max 10'), findsOneWidget);
      expect(find.text('Passing grade: 55%'), findsOneWidget);
      expect(find.text('Overall'), findsOneWidget);
      expect(find.text('Result'), findsOneWidget);
    });

    testWidgets('every cell state has its own label', (tester) async {
      await _ta(_fake()).pump(tester, _url);
      // Published mark, and the draft mark with its label.
      expect(find.text('72.5 / 100'), findsOneWidget);
      expect(find.text('15 / 20'), findsOneWidget);
      expect(find.widgetWithText(StatusChip, 'Draft'), findsOneWidget);
      expect(find.text('Awaiting grade'), findsOneWidget);
      expect(find.text('Missing'), findsOneWidget);
      expect(find.text('Counts as 0'), findsOneWidget);
      // Alice a3 plus the three of Cy.
      expect(find.text('Not due'), findsNWidgets(4));
    });

    testWidgets('overall, Provisional, Pass, Fail and No grades yet', (
      tester,
    ) async {
      await _ta(_fake()).pump(tester, _url);
      expect(find.text('68.4%'), findsOneWidget);
      expect(find.text('12%'), findsOneWidget);
      expect(find.widgetWithText(StatusChip, 'Provisional'), findsOneWidget);
      final pass = tester.widget<StatusChip>(
        find.widgetWithText(StatusChip, 'Pass'),
      );
      expect(pass.tone, StatusTone.success);
      final fail = tester.widget<StatusChip>(
        find.widgetWithText(StatusChip, 'Fail'),
      );
      expect(fail.tone, StatusTone.error);
      // Cy has no overall grade: no percent and no chip, only the note.
      expect(find.text('No grades yet'), findsOneWidget);
      expect(find.byType(StatusChip), findsNWidgets(4));
    });

    testWidgets('shows what the server sent, nothing worked out here', (
      tester,
    ) async {
      // An overall grade below the passing grade that the server calls Pass,
      // and a mark that does not add up: both are shown as received.
      final repo = FakeGradebookRepository(
        assignments: [_assignment('a1', 'Essay')],
        students: [
          _student(
            's1',
            'Odd Student',
            [('a1', GradebookCellState.published, 100)],
            overall: 3.5,
            result: GradebookResult.pass,
          ),
        ],
      )..passingGrade = 90;
      await _ta(repo).pump(tester, _url);
      expect(find.text('3.5%'), findsOneWidget);
      expect(find.widgetWithText(StatusChip, 'Pass'), findsOneWidget);
      expect(find.widgetWithText(StatusChip, 'Fail'), findsNothing);
    });

    testWidgets('server text with markup is shown literally', (tester) async {
      final repo = FakeGradebookRepository(
        assignments: [_assignment('a1', '<b>Essay</b>')],
        students: [
          _student('s1', '<i>Eve</i>', [
            ('a1', GradebookCellState.awaitingGrade, null),
          ]),
        ],
      );
      await _ta(repo).pump(tester, _url);
      expect(find.text('<b>Essay</b>'), findsOneWidget);
      expect(find.text('<i>Eve</i>'), findsOneWidget);
    });

    testWidgets('a cell without data from the server is "not available"', (
      tester,
    ) async {
      final repo = FakeGradebookRepository(
        assignments: [_assignment('a1', 'Essay')],
        students: [_student('s1', 'Dan', const [])],
      );
      await _ta(repo).pump(tester, _url);
      expect(find.text('—'), findsNWidgets(2)); // the cell and the result
    });

    testWidgets('has one semantic sentence per mark cell', (tester) async {
      final handle = tester.ensureSemantics();
      await _ta(_fake()).pump(tester, _url);
      expect(
        find.bySemanticsLabel('Alice Student, Essay: 72.5 / 100'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Bob Student, Essay: Missing, Counts as 0'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('no students: an empty note, no table, no paging', (
      tester,
    ) async {
      final repo = FakeGradebookRepository(
        assignments: [_assignment('a1', 'Essay')],
      );
      await _ta(repo).pump(tester, _url);
      expect(
        find.text('No students are enrolled in this offering.'),
        findsOneWidget,
      );
      expect(find.text('Overall'), findsNothing);
      expect(find.byTooltip('Next page'), findsNothing);
    });

    testWidgets('no assignments: an empty note', (tester) async {
      final repo = FakeGradebookRepository(
        students: [_student('s1', 'Alice Student', const [])],
      );
      await _ta(repo).pump(tester, _url);
      expect(
        find.text(
          'This offering has no assignments yet, so there are no marks to '
          'show.',
        ),
        findsOneWidget,
      );
      expect(find.text('Overall'), findsNothing);
    });

    testWidgets('an error shows its message and Try again reloads', (
      tester,
    ) async {
      final repo = _fake()..failure = const ForbiddenFailure();
      await _ta(repo).pump(tester, _url);
      expect(
        find.text('You do not have permission to do this.'),
        findsOneWidget,
      );
      repo.failure = null;
      await tapVisible(tester, find.text('Try again'));
      expect(find.text('Alice Student'), findsOneWidget);
    });

    testWidgets('a 404 for the offering shows the not found view', (
      tester,
    ) async {
      final app = StudentApp(
        user: taOf('o1'),
        offerings: FakeOfferingRepository(),
      );
      await app.pump(tester, _url);
      expect(find.text('Alice Student'), findsNothing);
      expect(
        find.text('This item was not found or you do not have access to it.'),
        findsOneWidget,
      );
    });

    testWidgets('paging asks the server for the next page', (tester) async {
      final repo = FakeGradebookRepository(
        assignments: [_assignment('a1', 'Essay')],
        students: [
          for (var i = 1; i <= 30; i++)
            _student(
              's$i',
              'Student ${i.toString().padLeft(2, '0')}',
              [('a1', GradebookCellState.published, i.toDouble())],
              overall: i.toDouble(),
              result: GradebookResult.fail,
            ),
        ],
      );
      await _ta(repo).pump(tester, _url);
      expect(find.text('Student 01'), findsOneWidget);
      expect(find.text('Student 26'), findsNothing);
      expect(find.textContaining('Page 1 of 2'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Next page'));
      expect(repo.calls, ['o1 1 25', 'o1 2 25']);
      expect(find.text('Student 26'), findsOneWidget);
      expect(find.text('Student 01'), findsNothing);
      expect(find.textContaining('Page 2 of 2'), findsOneWidget);
    });
  });

  group('layout', () {
    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow and a sticky name', (
        tester,
      ) async {
        await _director(_fake()).pump(tester, _url, width: width);
        expect(tester.takeException(), isNull);
        expect(find.text('Alice Student'), findsOneWidget);
        if (width < 600) {
          // The table, not the page, scrolls sideways: the last column is
          // wider than the table and the name stays where it is.
          final nameBefore = tester.getTopLeft(find.text('Alice Student'));
          final scroll = find.descendant(
            of: find.byType(GradebookTable),
            matching: find.byType(SingleChildScrollView),
          );
          expect(scroll, findsOneWidget);
          await tester.drag(scroll, const Offset(-300, 0));
          await tester.pumpAndSettle();
          expect(tester.getTopLeft(find.text('Alice Student')), nameBefore);
          expect(tester.takeException(), isNull);
        }
      });
    }

    testWidgets('large text does not overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await _ta(_fake()).pump(tester, _url, width: 800);
      expect(tester.takeException(), isNull);
      expect(find.text('Alice Student'), findsOneWidget);
    });
  });

  group('GradebookViewModel', () {
    testWidgets('loads page 1 and ignores a stale page', (tester) async {
      final repo = _fake();
      final app = _ta(repo);
      await app.pump(tester, _url);
      final container = app.container(tester);
      final provider = gradebookViewModelProvider('o1');
      final notifier = container.read(provider.notifier);
      await notifier.goToPage(0); // ignored
      expect(repo.calls, ['o1 1 25']);
      await notifier.goToPage(1);
      expect(repo.calls, ['o1 1 25', 'o1 1 25']);
      expect(container.read(provider).requireValue.students.page, 1);
    });
  });
}
