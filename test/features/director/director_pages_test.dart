import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/ui/app_theme.dart';
import 'package:frontend/features/auth/presentation/viewmodels/login_view_model.dart';
import 'package:frontend/features/director/director_providers.dart';
import 'package:frontend/features/director/director_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/utils/date_format.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:frontend/features/courses/presentation/widgets/date_time_field.dart';
import 'package:frontend/features/director/domain/entities/staff.dart';
import 'package:frontend/features/grades/domain/entities/submission_grade.dart';

import '../../core/network/support.dart';
import '../../core/ui/support.dart';
import '../../support/harness.dart';
import '../staff/staff_support.dart' hide directorUser;
import '../student_support.dart';
import 'director_support.dart';

const _published = GradeStatus.published;

FakeOfferingRepository _directed({int count = 1}) => FakeOfferingRepository(
  directed: [for (var i = 1; i <= count; i++) offering('o$i', code: 'CS10$i')],
);

/// A Course Director of `o1` over fakes. [table] gives the submissions.
StudentApp _app({
  FakeDirectorRepository? director,
  FakeSubmissionRepository? submissions,
  FakeGradeRepository? grades,
  FakeAssignmentRepository? assignments,
  FakeMaterialRepository? materials,
  FakeOfferingRepository? offerings,
  AppUser? user,
}) => StudentApp(
  user: user ?? directorOf('o1'),
  now: DateTime.utc(2020, 1, 1),
  offerings: offerings ?? _directed(),
  director: director,
  submissions: submissions,
  grades: grades,
  assignments: assignments,
  materials: materials,
);

/// Accepts the date and time pickers with their defaults.
Future<void> pickDateTime(WidgetTester tester, Finder field) async {
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

const _submissionsUrl = '/offerings/o1/assignments/a1/submissions';

void main() {
  group('DirectedOfferingsPage', () {
    testWidgets('lists the offerings with Staff, Assignments, New offering', (
      tester,
    ) async {
      final a = _app(offerings: _directed(count: 2));
      await a.pump(tester, '/director/offerings');
      expect(find.text('CS101'), findsOneWidget);
      expect(find.text('CS102'), findsOneWidget);
      expect(find.text('Intro to Security'), findsNWidgets(2));
      expect(find.text('2026/27'), findsNWidgets(2));
      expect(find.text('Autumn'), findsNWidgets(2));
      expect(find.text('1 Sep 2026 to 15 Jan 2027'), findsNWidgets(2));
      expect(find.text('Staff'), findsNWidgets(2));
      expect(find.text('Assignments'), findsNWidgets(2));
      expect(find.text('New offering'), findsNWidgets(2));
      expect(find.text('Create course'), findsWidgets);
      // The newest announcements are at the top.
      expect(find.text('Latest announcements'), findsOneWidget);
      expect(a.location, '/director/offerings');
    });

    testWidgets('Staff, Assignments and New offering go to their routes', (
      tester,
    ) async {
      final a = _app(
        director: FakeDirectorRepository(
          assignments: [directorAssignment('a1')],
        ),
      );
      await a.pump(tester, '/director/offerings');
      await tapVisible(tester, find.text('Staff'));
      expect(a.location, '/director/offerings/o1/staff');
      await a.pump(tester, '/director/offerings');
      await tapVisible(tester, find.text('Assignments'));
      expect(a.location, '/director/offerings/o1/assignments');
      await a.pump(tester, '/director/offerings');
      await tapVisible(tester, find.text('New offering'));
      expect(a.location, '/director/courses/c-o1/offerings/new');
      await a.pump(tester, '/director/offerings');
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Create course'),
      );
      expect(a.location, '/director/courses/new');
    });

    testWidgets(
      'Passing grade shows the value and the dialog saves a new one',
      (tester) async {
        final d = FakeDirectorRepository();
        final a = _app(director: d);
        await a.pump(tester, '/director/offerings');
        expect(find.text('50%'), findsOneWidget);
        await tapVisible(
          tester,
          find.widgetWithText(TextButton, 'Passing grade'),
        );
        expect(find.text('Edit passing grade'), findsOneWidget);
        expect(
          tester
              .widget<TextFormField>(field('Passing grade (%)'))
              .controller
              ?.text,
          '50',
        );
        await tester.enterText(field('Passing grade (%)'), '65');
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        expect(d.passingGrades.single, ('o1', 65.0));
        expect(find.text('Passing grade saved.'), findsOneWidget);
        expect(find.text('Edit passing grade'), findsNothing);
      },
    );

    testWidgets('the dialog refuses a grade above 100 and sends nothing', (
      tester,
    ) async {
      final d = FakeDirectorRepository();
      final a = _app(director: d);
      await a.pump(tester, '/director/offerings');
      await tapVisible(
        tester,
        find.widgetWithText(TextButton, 'Passing grade'),
      );
      await tester.enterText(field('Passing grade (%)'), '101');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(d.passingGrades, isEmpty);
      expect(find.text('Must be between 0 and 100'), findsOneWidget);
    });

    testWidgets('an empty list says how to start', (tester) async {
      final a = _app(offerings: FakeOfferingRepository());
      await a.pump(tester, '/director/offerings');
      expect(
        find.textContaining('You do not direct any offering'),
        findsOneWidget,
      );
    });

    testWidgets('a 403 shows a fixed message', (tester) async {
      final a = _app(
        offerings: FakeOfferingRepository(failure: const ForbiddenFailure()),
      );
      await a.pump(tester, '/director/offerings');
      expect(
        find.text('You do not have permission to do this.'),
        findsOneWidget,
      );
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow', (tester) async {
        final a = _app(
          offerings: FakeOfferingRepository(
            directed: [offering('o1', title: 'A very long course title ' * 6)],
          ),
        );
        await a.pump(tester, '/director/offerings', width: width);
        expect(tester.takeException(), isNull);
        expect(find.text('CS101'), findsOneWidget);
        expect(find.text('New offering'), findsOneWidget);
      });
    }
  });

  group('DirectorAssignmentsPage (D98) and the director shell', () {
    FakeDirectorRepository director() => FakeDirectorRepository(
      assignments: [
        directorAssignment('a1', title: 'Essay <b>1</b>', maxMark: 87.5),
        directorAssignment(
          'a2',
          title: 'Project',
          dueAt: DateTime.utc(2027, 1, 5, 9),
          maxMark: 100,
        ),
      ],
    );

    testWidgets('lists title, due date and max mark and links to the '
        'submissions', (tester) async {
      final d = director();
      final assignments = FakeAssignmentRepository([assignment('x')]);
      final a = _app(director: d, assignments: assignments);
      await a.pump(tester, '/director/offerings/o1/assignments');
      expect(find.text('Essay <b>1</b>'), findsOneWidget);
      expect(find.text('Project'), findsOneWidget);
      expect(
        find.text(formatDateTime(DateTime.utc(2026, 12, 1, 12))),
        findsOneWidget,
      );
      expect(find.text('87.5'), findsOneWidget);
      // The header comes from the directed list.
      expect(find.text('CS101 · Intro to Security'), findsOneWidget);
      // The normal assignment list (403 for a CD) is never asked.
      expect(assignments.pages, isEmpty);
      expect(d.assignmentCalls, ['o1 1 20']);
      await tapVisible(tester, find.text('Project'));
      expect(a.location, '/offerings/o1/assignments/a2/submissions');
    });

    testWidgets('View submissions opens the submissions page', (tester) async {
      final a = _app(director: director());
      await a.pump(tester, '/director/offerings/o1/assignments');
      await tapVisible(tester, find.text('View submissions').first);
      expect(a.location, '/offerings/o1/assignments/a1/submissions');
    });

    testWidgets('the tabs are Assignments, Staff and Gradebook, never '
        'Materials or Announcements', (tester) async {
      final a = _app(director: director());
      await a.pump(tester, '/director/offerings/o1/assignments');
      expect(find.widgetWithText(Tab, 'Assignments'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Staff'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Gradebook'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Materials'), findsNothing);
      expect(find.widgetWithText(Tab, 'Announcements'), findsNothing);
      expect(find.byType(Tab), findsNWidgets(3));
      // No upload and no create assignment.
      expect(find.text('Upload material'), findsNothing);
      expect(find.text('New assignment'), findsNothing);
      expect(find.byIcon(Icons.upload_file), findsNothing);
      await tapVisible(tester, find.widgetWithText(Tab, 'Staff'));
      expect(a.location, '/director/offerings/o1/staff');
      await tapVisible(tester, find.widgetWithText(Tab, 'Assignments'));
      expect(a.location, '/director/offerings/o1/assignments');
    });

    testWidgets('CD edit page has no materials link: the materials route '
        'shows a note and asks for nothing', (tester) async {
      final materials = FakeMaterialRepository([material('m1')]);
      final assignments = FakeAssignmentRepository([assignment('a1')]);
      final a = _app(materials: materials, assignments: assignments);
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.byType(Tab), findsNothing);
      expect(find.widgetWithText(Tab, 'Materials'), findsNothing);
      expect(find.text('Upload material'), findsNothing);
      expect(find.text('Lecture 1'), findsNothing);
      expect(
        find.textContaining('Course Directors do not have access'),
        findsOneWidget,
      );
      expect(materials.offeringIds, isEmpty);
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('New assignment'), findsNothing);
      expect(find.text('Essay'), findsNothing);
      expect(assignments.pages, isEmpty);
      await a.pump(tester, '/offerings/o1/announcements');
      expect(find.text('New announcement'), findsNothing);
      expect(find.byType(Tab), findsNothing);
    });

    testWidgets('another offering of the director is found by id', (
      tester,
    ) async {
      final a = StudentApp(
        user: makeUserDirectorOf(['o1', 'o2']),
        offerings: _directed(count: 2),
        director: director(),
      );
      await a.pump(tester, '/director/offerings/o2/staff');
      expect(find.text('CS102 · Intro to Security'), findsOneWidget);
    });

    testWidgets('a student of the offering sees the normal tabs and no '
        'director tab', (tester) async {
      final a = StudentApp(
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        materials: FakeMaterialRepository([material('m1')]),
      );
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.byType(Tab), findsNWidgets(2));
      expect(find.widgetWithText(Tab, 'Staff'), findsNothing);
      expect(find.text('Lecture 1'), findsOneWidget);
    });

    testWidgets('a 404 for the offering shows the not found view', (
      tester,
    ) async {
      final a = _app(offerings: FakeOfferingRepository());
      await a.pump(tester, '/director/offerings/o1/assignments');
      expect(find.text(notFoundText), findsOneWidget);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('the D98 page renders at $width with no overflow', (
        tester,
      ) async {
        final d = FakeDirectorRepository(
          assignments: [directorAssignment('a1', title: 'T' * 120)],
        );
        final a = _app(director: d);
        await a.pump(
          tester,
          '/director/offerings/o1/assignments',
          width: width,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the submissions page for a Course Director', () {
    final publishedGrade = submissionGrade(
      's2',
      mark: 91.25,
      status: _published,
      feedback: 'Excellent',
      etag: '"77"',
    );

    FakeSubmissionRepository table() => FakeSubmissionRepository()
      ..staffItems = [
        staffSubmission(
          's1',
          studentName: 'Alice Student',
          grade: submissionGrade('s1', mark: 70, feedback: 'ok'),
        ),
        staffSubmission(
          's2',
          studentName: 'Bob Builder',
          filename: 'bob.pdf',
          grade: publishedGrade,
        ),
        staffSubmission('s3', studentName: 'Cara Coder', filename: 'cara.zip'),
      ];

    ({
      StudentApp app,
      FakeSubmissionRepository subs,
      FakeGradeRepository grades,
      FakeAssignmentRepository assignments,
    })
    setup({FakeSubmissionRepository? submissions, double maxMark = 100}) {
      final subs = submissions ?? table();
      final grades = FakeGradeRepository(const [], linked: subs);
      final assignments = FakeAssignmentRepository([assignment('a1')]);
      final app = _app(
        director: FakeDirectorRepository(
          assignments: [
            directorAssignment('a1', title: 'Essay', maxMark: maxMark),
          ],
        ),
        submissions: subs,
        grades: grades,
        assignments: assignments,
      );
      return (app: app, subs: subs, grades: grades, assignments: assignments);
    }

    testWidgets('Edit grade only on the published row, a note on the others, '
        'no Publish and no draft editor', (tester) async {
      final s = setup();
      await s.app.pump(tester, _submissionsUrl);
      expect(find.text('Submissions: Essay'), findsOneWidget);
      expect(find.text('Maximum mark: 100'), findsOneWidget);
      expect(find.text('Edit grade'), findsOneWidget);
      expect(find.byIcon(Icons.edit_note), findsOneWidget);
      expect(
        find.text('Only published grades can be edited.'),
        findsNWidgets(2),
      );
      expect(find.text('Publish'), findsNothing);
      expect(find.text('Publish all drafts'), findsNothing);
      expect(find.byIcon(Icons.publish), findsNothing);
      // No draft editor (it is "Grade" for ungraded, "Edit grade" for a draft).
      expect(find.widgetWithText(TextButton, 'Grade'), findsNothing);
      expect(
        find.text(
          'Published grades can only be changed by the Course Director.',
        ),
        findsNothing,
      );
      // Downloads stay.
      expect(find.text('Download'), findsNWidgets(3));
      // The header came from the D98 list, not the staff assignment list.
      expect(s.assignments.pages, isEmpty);
    });

    testWidgets('the Edit grade dialog starts with the mark and feedback and '
        'sends only the changed mark with the etag', (tester) async {
      final s = setup();
      await s.app.pump(tester, _submissionsUrl);
      await tapVisible(tester, find.text('Edit grade'));
      expect(find.text('Edit published grade: Bob Builder'), findsOneWidget);
      expect(
        tester.widget<TextFormField>(field('Mark')).controller?.text,
        '91.25',
      );
      expect(
        tester.widget<TextFormField>(field('Feedback')).controller?.text,
        'Excellent',
      );
      await tester.enterText(field('Mark'), '95');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      final call = s.grades.edited.single;
      expect(call.submissionId, 's2');
      expect(call.etag, '"77"');
      expect(call.edit.mark, 95);
      expect(call.edit.feedback, isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Grade updated.'), findsOneWidget);
      // The row shows the new mark with no second table request.
      expect(find.text('95 / 100'), findsOneWidget);
      expect(s.subs.staffCalls, hasLength(1));
      // A second edit sends the new etag.
      await tapVisible(tester, find.text('Edit grade'));
      await tester.enterText(field('Mark'), '96');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(s.grades.edited.map((e) => e.etag), ['"77"', '"101"']);
    });

    testWidgets('clearing the feedback sends an empty string', (tester) async {
      final s = setup();
      await s.app.pump(tester, _submissionsUrl);
      await tapVisible(tester, find.text('Edit grade'));
      await tester.enterText(field('Feedback'), '');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(s.grades.edited.single.edit.mark, isNull);
      expect(s.grades.edited.single.edit.feedback, '');
    });

    testWidgets('saving with no change says so and sends nothing', (
      tester,
    ) async {
      final s = setup();
      await s.app.pump(tester, _submissionsUrl);
      await tapVisible(tester, find.text('Edit grade'));
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(s.grades.edited, isEmpty);
      expect(
        find.text('Change the mark or the feedback first.'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('a mark above the maximum is refused under the field', (
      tester,
    ) async {
      final s = setup(maxMark: 100);
      await s.app.pump(tester, _submissionsUrl);
      await tapVisible(tester, find.text('Edit grade'));
      await tester.enterText(field('Mark'), '101');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Must be between 0 and 100'), findsOneWidget);
      expect(s.grades.edited, isEmpty);
    });

    testWidgets('after a server 400 the user can fix the mark and save again', (
      tester,
    ) async {
      final s = setup();
      await s.app.pump(tester, _submissionsUrl);
      await tapVisible(tester, find.text('Edit grade'));
      s.grades.editFailure = const ValidationFailure({
        'mark': ['The mark is not allowed.'],
      });
      await tester.enterText(field('Mark'), '50');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('The mark is not allowed.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      s.grades.editFailure = null;
      await tester.enterText(field('Mark'), '60');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(s.grades.edited, hasLength(2));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('60 / 100'), findsOneWidget);
    });

    testWidgets('409 version_conflict closes the editor, shows the message '
        'and reloads the table', (tester) async {
      final s = setup();
      await s.app.pump(tester, _submissionsUrl);
      await tapVisible(tester, find.text('Edit grade'));
      s.grades.editFailure = const ConflictFailure(
        code: 'grade.version_conflict',
      );
      await tester.enterText(field('Mark'), '50');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.text(
          'This grade was changed by someone else. Reload and try again.',
        ),
        findsOneWidget,
      );
      expect(s.subs.staffCalls.length, greaterThanOrEqualTo(2));
    });

    testWidgets('428 says to reload', (tester) async {
      final s = setup();
      await s.app.pump(tester, _submissionsUrl);
      await tapVisible(tester, find.text('Edit grade'));
      s.grades.editFailure = const PreconditionRequiredFailure(
        code: 'grade.if_match_required',
      );
      await tester.enterText(field('Mark'), '50');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Reload and try again.'), findsOneWidget);
      expect(s.subs.staffCalls.length, greaterThanOrEqualTo(2));
    });

    testWidgets('409 not_published shows its message', (tester) async {
      final s = setup();
      await s.app.pump(tester, _submissionsUrl);
      await tapVisible(tester, find.text('Edit grade'));
      s.grades.editFailure = const ConflictFailure(code: 'grade.not_published');
      await tester.enterText(field('Mark'), '50');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Only published grades can be edited.'), findsWidgets);
      expect(s.subs.staffCalls.length, greaterThanOrEqualTo(2));
    });

    testWidgets('Download uses the submission download path', (tester) async {
      final s = setup();
      await s.app.pump(tester, _submissionsUrl);
      await tapVisible(tester, find.text('Download').first);
      expect(s.app.downloads, ['/api/offerings/o1/submissions/s1/download']);
    });

    testWidgets('Back to assignments goes to the D98 page', (tester) async {
      final s = setup();
      await s.app.pump(tester, _submissionsUrl);
      await tapVisible(tester, find.text('Back to assignments'));
      expect(s.app.location, '/director/offerings/o1/assignments');
    });

    testWidgets('an assignment that is not in the D98 list is not found', (
      tester,
    ) async {
      final s = setup();
      await s.app.pump(tester, '/offerings/o1/assignments/zz/submissions');
      expect(find.text(notFoundText), findsOneWidget);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow, dialog included', (
        tester,
      ) async {
        final s = setup();
        await s.app.pump(tester, _submissionsUrl, width: width);
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.text('Edit grade'));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('TA and Lecturer keep their controls and never get the CD action', () {
    final published = submissionGrade('s2', status: _published, etag: '"9"');
    FakeSubmissionRepository table() =>
        FakeSubmissionRepository()
          ..staffItems = [
            staffSubmission('s1', grade: submissionGrade('s1')),
            staffSubmission('s2', grade: published),
            staffSubmission('s3'),
          ];

    testWidgets('a Lecturer: grade, publish, publish all, a note on the '
        'published row, no CD action', (tester) async {
      final subs = table();
      final a = StudentApp(
        user: lecturerOf('o1'),
        offerings: staffOfferings(),
        assignments: FakeAssignmentRepository([assignment('a1')]),
        submissions: subs,
        grades: FakeGradeRepository(const [], linked: subs),
      );
      await a.pump(tester, _submissionsUrl);
      expect(find.text('Publish all drafts'), findsOneWidget);
      // No per-row Publish for anyone.
      expect(find.text('Publish'), findsNothing);
      expect(find.text('Edit grade'), findsOneWidget); // the draft row
      expect(
        find.widgetWithText(TextButton, 'Grade'),
        findsOneWidget,
      ); // ungraded
      expect(
        find.text(
          'Published grades can only be changed by the Course Director.',
        ),
        findsOneWidget,
      );
      expect(find.text('Only published grades can be edited.'), findsNothing);
      expect(find.text('Back to assignment'), findsOneWidget);
    });

    testWidgets('a TA: grade, no publish, no CD action', (tester) async {
      final subs = table();
      final a = StudentApp(
        user: taOf('o1'),
        offerings: staffOfferings(roles: const ['TA']),
        assignments: FakeAssignmentRepository([assignment('a1')]),
        submissions: subs,
        grades: FakeGradeRepository(const [], linked: subs),
      );
      await a.pump(tester, _submissionsUrl);
      expect(find.text('Publish'), findsNothing);
      expect(find.text('Publish all drafts'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Grade'), findsOneWidget);
      expect(find.text('Only published grades can be edited.'), findsNothing);
      expect(find.text('Edit published grade'), findsNothing);
    });

    testWidgets('a TA keeps Weeks and Announcements, gets Gradebook and keeps '
        'the upload button', (tester) async {
      final a = StudentApp(
        user: taOf('o1'),
        offerings: staffOfferings(roles: const ['TA']),
        materials: FakeMaterialRepository([material('m1')]),
      );
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.byType(Tab), findsNWidgets(3));
      expect(find.widgetWithText(Tab, 'Gradebook'), findsOneWidget);
      expect(find.text('Upload material'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Staff'), findsNothing);
    });
  });

  group('CreateCoursePage', () {
    testWidgets('the department is the director\'s own, read-only, and the '
        'programmes are its programmes', (tester) async {
      final a = _app();
      await a.pump(tester, '/director/courses/new');
      // Read-only text, not a dropdown.
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('department')),
          matching: find.text('Computer Science'),
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'You have no department, so you cannot create a course. '
          'Ask a System Admin to set your department.',
        ),
        findsNothing,
      );
      await tester.ensureVisible(find.text('Programme (optional)'));
      await tester.tap(find.text('Programme (optional)'));
      await tester.pumpAndSettle();
      expect(find.text('BSC · BSc Computing'), findsOneWidget);
      expect(find.text('MSC · MSc Security'), findsOneWidget);
      // Another department's programmes are never offered.
      expect(find.text('PURE · Pure Maths'), findsNothing);
    });

    testWidgets('after a real login the director\'s session has the '
        'department and Create is enabled', (tester) async {
      setWindow(tester, 1200, 900);
      final director = directorOf('o1');
      final h = Harness(
        initial: const SessionSignedOut(),
        overrides: [
          directorRepositoryProvider.overrideWithValue(
            FakeDirectorRepository(),
          ),
        ],
        handler: (r) => r.path == '/api/auth/login'
            ? Reply(200, loginJson(director, 'tok'))
            : const Reply(500),
      );
      addTearDown(h.dispose);
      final router = GoRouter(
        initialLocation: '/director/courses/new',
        routes: directorRoutes,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: MaterialApp.router(
            theme: buildTheme(Brightness.light),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Signed out: no department, so Create is off.
      final create = find.widgetWithText(FilledButton, 'Create');
      expect(tester.widget<FilledButton>(create).onPressed, isNull);

      final sub = h.container.listen(loginViewModelProvider, (_, _) {});
      addTearDown(sub.close);
      await tester.runAsync(
        () => h.container
            .read(loginViewModelProvider.notifier)
            .submit(email: 'cd@example.com', password: 'pw'),
      );
      await tester.pumpAndSettle();

      final user = (h.state as SessionSignedIn).user;
      expect(user.departmentId, 'd1');
      expect(user.departmentName, 'Computer Science');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('department')),
          matching: find.text('Computer Science'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('You have no department'), findsNothing);
      expect(tester.widget<FilledButton>(create).onPressed, isNotNull);
    });

    testWidgets('a director with no department sees a message and cannot '
        'submit', (tester) async {
      final d = FakeDirectorRepository();
      final a = _app(
        director: d,
        user: directorOf('o1', withDepartment: false),
      );
      await a.pump(tester, '/director/courses/new');
      expect(
        find.text(
          'You have no department, so you cannot create a course. '
          'Ask a System Admin to set your department.',
        ),
        findsOneWidget,
      );
      await tester.enterText(field('Course code'), 'cs101');
      await tester.enterText(field('Title'), 'Intro');
      await tester.enterText(field('Credits'), '15');
      final create = find.widgetWithText(FilledButton, 'Create');
      await tester.ensureVisible(create);
      expect(tester.widget<FilledButton>(create).onPressed, isNull);
      expect(d.courses, isEmpty);
    });

    testWidgets('a 422 no_department answer shows the same message', (
      tester,
    ) async {
      final d = FakeDirectorRepository()
        ..createCourseFailure = const ValidationFailure(
          {},
          code: 'course_director.no_department',
        );
      final a = _app(director: d);
      await a.pump(tester, '/director/courses/new');
      await tester.enterText(field('Course code'), 'cs101');
      await tester.enterText(field('Title'), 'Intro');
      await tester.enterText(field('Credits'), '15');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      expect(find.textContaining('You have no department'), findsOneWidget);
    });

    testWidgets('the code is upper case as the user types and limited', (
      tester,
    ) async {
      final a = _app();
      await a.pump(tester, '/director/courses/new');
      await tester.enterText(field('Course code'), 'cs-1 01');
      expect(
        tester.widget<TextFormField>(field('Course code')).controller?.text,
        'CS101',
      );
      TextField inner(String label) => tester.widget<TextField>(
        find.descendant(of: field(label), matching: find.byType(TextField)),
      );
      expect(inner('Course code').maxLength, 20);
      expect(inner('Title').maxLength, 200);
      expect(inner('Description (optional)').maxLength, 4000);
      expect(inner('Credits').maxLength, 3);
    });

    testWidgets('valid data creates the course and goes straight to Create '
        'offering with a message', (tester) async {
      final d = FakeDirectorRepository();
      final a = _app(director: d);
      await a.pump(tester, '/director/courses/new');
      await tester.enterText(field('Course code'), 'cs101');
      await tester.enterText(field('Title'), '  Intro to Security ');
      await tester.enterText(field('Credits'), '15');
      await tester.enterText(field('Description (optional)'), 'About it');
      await tester.ensureVisible(find.text('Programme (optional)'));
      await tester.tap(find.text('Programme (optional)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BSC · BSc Computing'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      final input = d.courses.single;
      expect(input.code, 'CS101');
      expect(input.title, 'Intro to Security');
      expect(input.credits, 15);
      expect(input.description, 'About it');
      expect(input.programmeId, 'p1');
      expect(a.location, '/director/courses/c-new/offerings/new');
      expect(
        find.text('Course created. Now add its first offering.'),
        findsOneWidget,
      );
      expect(find.text('Create offering'), findsWidgets);
    });

    testWidgets('empty fields show errors and send nothing', (tester) async {
      final d = FakeDirectorRepository();
      final a = _app(director: d);
      await a.pump(tester, '/director/courses/new');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      expect(d.courses, isEmpty);
      expect(find.text('2-20 uppercase letters or digits'), findsWidgets);
      expect(find.text('Title is required'), findsOneWidget);
      expect(find.text('Between 1 and 120'), findsWidgets);
    });

    testWidgets('409 shows the message under the code, 400 under its field', (
      tester,
    ) async {
      final d = FakeDirectorRepository()
        ..createCourseFailure = const ConflictFailure(
          code: 'course.code_taken',
        );
      final a = _app(director: d);
      await a.pump(tester, '/director/courses/new');
      await tester.enterText(field('Course code'), 'cs101');
      await tester.enterText(field('Title'), 'Intro');
      await tester.enterText(field('Credits'), '15');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      expect(find.text('This course code is already used.'), findsOneWidget);
      expect(a.location, '/director/courses/new');
      // The user changes the code and tries again: this time a 400.
      d.createCourseFailure = const ValidationFailure({
        'title': ['Bad title.'],
      });
      await tester.enterText(field('Course code'), 'cs102');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      expect(find.text('This course code is already used.'), findsNothing);
      expect(find.text('Bad title.'), findsOneWidget);
      expect(d.courses, hasLength(2));
    });

    testWidgets('403 shows a fixed message', (tester) async {
      final d = FakeDirectorRepository()
        ..createCourseFailure = const ForbiddenFailure();
      final a = _app(director: d);
      await a.pump(tester, '/director/courses/new');
      await tester.enterText(field('Course code'), 'cs101');
      await tester.enterText(field('Title'), 'Intro');
      await tester.enterText(field('Credits'), '15');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      expect(
        find.text('You do not have permission to do this.'),
        findsOneWidget,
      );
    });

    testWidgets('a departments error has a retry', (tester) async {
      final d = FakeDirectorRepository()
        ..departmentsFailure = const ForbiddenFailure();
      final a = _app(director: d);
      await a.pump(tester, '/director/courses/new');
      expect(
        find.text('You do not have permission to do this.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow', (tester) async {
        final a = _app();
        await a.pump(
          tester,
          '/director/courses/new',
          width: width,
          height: 700,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('CreateOfferingPage', () {
    const url = '/director/courses/c9/offerings/new';

    Future<void> chooseSemester(WidgetTester tester, String term) async {
      await tester.ensureVisible(find.text('Semester').first);
      await tester.tap(find.text('Semester').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(term).last);
      await tester.pumpAndSettle();
    }

    Finder calculated(String text) => find.descendant(
      of: find.byKey(const ValueKey('calculated-dates')),
      matching: find.text(text),
    );

    testWidgets('valid data creates the offering (no dates sent) and goes '
        'back to the directed offerings', (tester) async {
      final d = FakeDirectorRepository();
      final a = _app(director: d);
      await a.pump(tester, url);
      await tester.enterText(field('Academic year'), '2026/27');
      await chooseSemester(tester, 'Semester 2');
      await tester.enterText(field('Passing grade (%)'), '60');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      final (courseId, input) = d.offerings.single;
      expect(courseId, 'c9');
      expect(input.academicYear, '2026/27');
      expect(input.semester.apiName, 'Semester 2');
      expect(input.passingGrade, 60);
      expect(a.location, '/director/offerings');
      expect(find.text('Offering created.'), findsOneWidget);
      expect(find.text('Directed offerings'), findsWidgets);
    });

    testWidgets('the dates are calculated and read-only', (tester) async {
      final a = _app();
      await a.pump(tester, url);
      expect(
        calculated('Enter a valid year and choose a semester'),
        findsOneWidget,
      );
      await tester.enterText(field('Academic year'), '2026/27');
      await chooseSemester(tester, 'Semester 1');
      expect(calculated('15 Sep 2026 to 15 Dec 2026'), findsOneWidget);
      await chooseSemester(tester, 'Semester 2');
      expect(calculated('15 Jan 2027 to 15 Apr 2027'), findsOneWidget);
      await tester.enterText(field('Academic year'), '2027/28');
      await tester.pump();
      expect(calculated('15 Jan 2028 to 15 Apr 2028'), findsOneWidget);
      // No date picker: the dates are not editable.
      expect(find.byIcon(Icons.event), findsNothing);
    });

    testWidgets('the passing grade starts at 50', (tester) async {
      final a = _app();
      await a.pump(tester, url);
      expect(
        tester
            .widget<TextFormField>(field('Passing grade (%)'))
            .controller
            ?.text,
        '50',
      );
    });

    testWidgets('empty fields show errors and send nothing', (tester) async {
      final d = FakeDirectorRepository();
      final a = _app(director: d);
      await a.pump(tester, url);
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      expect(d.offerings, isEmpty);
      expect(find.text('Format YYYY/YY, for example 2025/26'), findsOneWidget);
      expect(find.text('Choose a semester'), findsOneWidget);
    });

    testWidgets('a wrong year is refused', (tester) async {
      final a = _app();
      await a.pump(tester, url);
      await tester.enterText(field('Academic year'), '2026/28');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      expect(
        find.text('The second year must follow the first, for example 2025/26'),
        findsOneWidget,
      );
    });

    testWidgets('a passing grade above 100 is refused', (tester) async {
      final d = FakeDirectorRepository();
      final a = _app(director: d);
      await a.pump(tester, url);
      await tester.enterText(field('Academic year'), '2026/27');
      await chooseSemester(tester, 'Semester 1');
      await tester.enterText(field('Passing grade (%)'), '120');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      expect(d.offerings, isEmpty);
      expect(find.text('Must be between 0 and 100'), findsOneWidget);
    });

    testWidgets('409 gives a clear message and stays on the form', (
      tester,
    ) async {
      final d = FakeDirectorRepository()
        ..createOfferingFailure = const ConflictFailure(
          code: 'offering.exists',
        );
      final a = _app(director: d);
      await a.pump(tester, url);
      await tester.enterText(field('Academic year'), '2026/27');
      await chooseSemester(tester, 'Semester 1');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      expect(
        find.text('An offering for this course, year and term already exists.'),
        findsOneWidget,
      );
      expect(a.location, url);
    });

    testWidgets('404 says the course is not found or not yours', (
      tester,
    ) async {
      final d = FakeDirectorRepository()
        ..createOfferingFailure = const NotFoundFailure(
          code: 'course.not_found',
        );
      final a = _app(director: d);
      await a.pump(tester, url);
      await tester.enterText(field('Academic year'), '2026/27');
      await chooseSemester(tester, 'Semester 1');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Create'));
      expect(
        find.text('This course was not found, or it is not yours.'),
        findsOneWidget,
      );
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow', (tester) async {
        final a = _app();
        await a.pump(tester, url, width: width, height: 700);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('OfferingStaffPage', () {
    FakeDirectorRepository director({List<StaffMember>? staff}) =>
        FakeDirectorRepository(
          staff:
              staff ??
              [
                staffMember('u1', name: 'Tara <b>TA</b>'),
                staffMember(
                  'u2',
                  name: 'Leo Lecturer',
                  universityId: null,
                  role: StaffRole.lecturer,
                  validUntil: DateTime.utc(2027, 6, 30, 12),
                ),
              ],
          people: [
            person('p1', name: 'Alice Adams', universityId: 'A1'),
            person('p2', name: 'Alan Turing', universityId: 'A2'),
            person('p3', name: 'Bob Brown', universityId: 'B3'),
          ],
        );

    const url = '/director/offerings/o1/staff';

    testWidgets('shows name, university id, role chip and dates, no email', (
      tester,
    ) async {
      final a = _app(director: director());
      await a.pump(tester, url);
      expect(find.text('Tara <b>TA</b>'), findsOneWidget);
      expect(find.text('T100'), findsOneWidget);
      expect(find.text('TA'), findsOneWidget);
      expect(find.text('Lecturer'), findsOneWidget);
      expect(find.text('–'), findsOneWidget);
      expect(
        find.text(formatDateTime(DateTime.utc(2026, 9, 1, 8))),
        findsNWidgets(2),
      );
      expect(
        find.text(formatDateTime(DateTime.utc(2027, 6, 30, 12))),
        findsOneWidget,
      );
      expect(find.text('No end date'), findsOneWidget);
      expect(find.textContaining('@'), findsNothing);
      expect(find.text('End assignment'), findsNWidgets(2));
      expect(find.text('Assign staff'), findsOneWidget);
    });

    testWidgets('an empty list has a text', (tester) async {
      final a = _app(director: director(staff: const []));
      await a.pump(tester, url);
      expect(find.text('No TA or Lecturer is assigned yet.'), findsOneWidget);
    });

    testWidgets('End assignment asks first, then deletes and reloads', (
      tester,
    ) async {
      final d = director();
      final a = _app(director: d);
      await a.pump(tester, url);
      await tapVisible(tester, find.text('End assignment').last);
      expect(find.text('End this assignment?'), findsOneWidget);
      // Cancel does nothing.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(d.ended, isEmpty);
      await tapVisible(tester, find.text('End assignment').last);
      await tester.tap(find.widgetWithText(FilledButton, 'End assignment'));
      await tester.pumpAndSettle();
      expect(d.ended.single, ('o1', 'u2', StaffRole.lecturer));
      expect(find.text('Leo Lecturer'), findsNothing);
      expect(find.text('Assignment ended.'), findsOneWidget);
    });

    testWidgets('a failed end shows a fixed message', (tester) async {
      final d = director()..endFailure = const NotFoundFailure();
      final a = _app(director: d);
      await a.pump(tester, url);
      await tapVisible(tester, find.text('End assignment').first);
      await tester.tap(find.widgetWithText(FilledButton, 'End assignment'));
      await tester.pumpAndSettle();
      expect(find.text(notFoundText), findsOneWidget);
    });

    testWidgets('Assign staff: search (debounced), pick, set an end time, '
        'assign', (tester) async {
      final d = director();
      final a = _app(director: d);
      await a.pump(tester, url);
      await tapVisible(tester, find.text('Assign staff'));
      expect(find.text('Assign staff'), findsNWidgets(2)); // button + title
      // Everyone with the role is listed at first (name and university id).
      expect(find.text('Alice Adams'), findsOneWidget);
      expect(find.text('A1'), findsOneWidget);
      expect(find.text('Bob Brown'), findsOneWidget);
      expect(d.searches.single.role, StaffRole.ta);
      d.searches.clear();
      // Typing: one request after the pause, with the last text.
      await tester.enterText(find.byType(TextField).first, 'a');
      await tester.enterText(find.byType(TextField).first, 'ala');
      await tester.pump(const Duration(milliseconds: 100));
      expect(d.searches, isEmpty);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(d.searches.single.query, 'ala');
      expect(find.text('Alan Turing'), findsOneWidget);
      expect(find.text('Alice Adams'), findsNothing);
      await tester.tap(find.text('Alan Turing'));
      await tester.pumpAndSettle();
      await pickDateTime(tester, find.byType(DateTimeField));
      await tester.tap(dialogButton('Assign'));
      await tester.pumpAndSettle();
      final (offeringId, input) = d.assigned.single;
      expect(offeringId, 'o1');
      expect(input.userId, 'p2');
      expect(input.role, StaffRole.ta);
      expect(input.validUntil, isNotNull);
      expect(input.validUntil!.isUtc, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Staff assigned.'), findsOneWidget);
      // The table reloaded and has the new person.
      expect(find.text('Alan Turing'), findsOneWidget);
    });

    testWidgets('the role selector searches the other role and clears the '
        'pick', (tester) async {
      final d = director();
      final a = _app(director: d);
      await a.pump(tester, url);
      await tapVisible(tester, find.text('Assign staff'));
      await tester.tap(find.text('Alice Adams'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      d.searches.clear();
      await tester.tap(find.text('Teaching assistant').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lecturer').last);
      await tester.pumpAndSettle();
      expect(d.searches.last.role, StaffRole.lecturer);
      expect(find.byIcon(Icons.check_circle), findsNothing);
    });

    testWidgets('assigning with no person asks to choose one', (tester) async {
      final d = director();
      final a = _app(director: d);
      await a.pump(tester, url);
      await tapVisible(tester, find.text('Assign staff'));
      await tester.tap(dialogButton('Assign'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a person from the list.'), findsOneWidget);
      expect(d.assigned, isEmpty);
    });

    testWidgets('409 staff.self_grading shows its message in the dialog', (
      tester,
    ) async {
      final d = director()
        ..assignFailure = const ConflictFailure(code: 'staff.self_grading');
      final a = _app(director: d);
      await a.pump(tester, url);
      await tapVisible(tester, find.text('Assign staff'));
      await tester.tap(find.text('Alice Adams'));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Assign'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'This person is a student of this offering and cannot also be staff.',
        ),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('409 already assigned and 404 have their messages', (
      tester,
    ) async {
      final d = director()
        ..assignFailure = const ConflictFailure(code: 'staff.already_assigned');
      final a = _app(director: d);
      await a.pump(tester, url);
      await tapVisible(tester, find.text('Assign staff'));
      await tester.tap(find.text('Alice Adams'));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Assign'));
      await tester.pumpAndSettle();
      expect(
        find.text('This person already has this role on the offering.'),
        findsOneWidget,
      );
      d.assignFailure = const NotFoundFailure(code: 'staff.target_not_found');
      await tester.tap(dialogButton('Assign'));
      await tester.pumpAndSettle();
      expect(find.text('This person cannot be assigned.'), findsOneWidget);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow, dialog included', (
        tester,
      ) async {
        final a = _app(director: director());
        await a.pump(tester, url, width: width);
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.text('Assign staff'));
        expect(tester.takeException(), isNull);
      });
    }
  });
}

const notFoundText = 'This item was not found or you do not have access to it.';

AppUser makeUserDirectorOf(List<String> offeringIds) => makeUser(
  global: const {Role.courseDirector},
  offering: [
    for (final id in offeringIds) OfferingRole(id, Role.courseDirector),
  ],
);
