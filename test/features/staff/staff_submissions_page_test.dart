import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/utils/date_format.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:frontend/features/grades/domain/entities/submission_grade.dart';
import 'package:frontend/features/grades/presentation/viewmodels/grade_publish_view_model.dart';
import 'package:frontend/features/submissions/presentation/viewmodels/assignment_submissions_view_model.dart';

import '../student_support.dart';
import 'staff_support.dart';

const _url = '/offerings/o1/assignments/a1/submissions';

void main() {
  final published = submissionGrade(
    's2',
    mark: 91.25,
    status: GradeStatus.published,
    feedback: 'Excellent',
  );

  FakeSubmissionRepository table() => FakeSubmissionRepository()
    ..staffItems = [
      staffSubmission(
        's1',
        studentName: 'Alice <b>Student</b>',
        universityId: 'U1001',
        isLate: true,
        grade: submissionGrade('s1', mark: 70, feedback: 'ok'),
      ),
      staffSubmission(
        's2',
        studentName: 'Bob Builder',
        universityId: null,
        filename: 'bob.pdf',
        grade: published,
      ),
      staffSubmission(
        's3',
        studentName: 'Cara Coder',
        universityId: 'U3003',
        filename: 'cara.zip',
      ),
    ];

  StudentApp appFor(
    AppUser user, {
    FakeSubmissionRepository? submissions,
    FakeGradeRepository? grades,
    List<String> roles = const ['Lecturer'],
    double maxMark = 100,
  }) {
    final subs = submissions ?? table();
    return StudentApp(
      user: user,
      now: DateTime.utc(2026, 11, 22, 12),
      offerings: staffOfferings(roles: roles),
      assignments: FakeAssignmentRepository([
        assignment('a1', title: 'Essay', maxMark: maxMark),
      ]),
      submissions: subs,
      grades: grades ?? FakeGradeRepository(const [], linked: subs),
    );
  }

  group('the table', () {
    testWidgets('shows the header and every column of a row', (tester) async {
      final app = appFor(lecturerOf('o1'));
      await app.pump(tester, _url);
      expect(find.text('Submissions: Essay'), findsOneWidget);
      expect(find.text('Maximum mark: 100'), findsOneWidget);
      expect(
        find.text('Due: ${formatDateTime(DateTime.utc(2026, 12, 1, 12))}'),
        findsOneWidget,
      );
      // Names are plain text: markup stays literal.
      expect(find.text('Alice <b>Student</b>'), findsOneWidget);
      expect(find.text('U1001'), findsOneWidget);
      expect(find.text('Bob Builder'), findsOneWidget);
      expect(find.text('essay.pdf'), findsOneWidget);
      expect(find.text('bob.pdf'), findsOneWidget);
      expect(find.text('4 KB'), findsNWidgets(3));
      expect(find.text('Late'), findsOneWidget);
      // The SHA-256 is short, selectable text.
      expect(find.text('0123456789ab'), findsNWidgets(3));
      expect(find.byType(SelectableText), findsNWidgets(3));
      // Grade status chips and marks.
      expect(find.text('Draft'), findsOneWidget);
      expect(find.text('Published'), findsOneWidget);
      expect(find.text('Not graded'), findsOneWidget);
      expect(find.text('70 / 100'), findsOneWidget);
      expect(find.text('91.25 / 100'), findsOneWidget);
    });

    testWidgets('Download uses the submission download path', (tester) async {
      final app = appFor(lecturerOf('o1'));
      await app.pump(tester, _url);
      await tapVisible(tester, find.text('Download').first);
      expect(app.downloads, ['/api/offerings/o1/submissions/s1/download']);
    });

    testWidgets('an empty list has a text', (tester) async {
      final app = appFor(
        lecturerOf('o1'),
        submissions: FakeSubmissionRepository(),
      );
      await app.pump(tester, _url);
      expect(
        find.text('No one has submitted this assignment yet.'),
        findsOneWidget,
      );
      // Nothing to publish.
      final all = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      expect(all.onPressed, isNull);
    });

    testWidgets('Back goes to the assignment', (tester) async {
      final app = appFor(lecturerOf('o1'));
      await app.pump(tester, _url);
      await tapVisible(tester, find.text('Back to assignment'));
      expect(app.location, '/offerings/o1/assignments/a1');
    });

    testWidgets('a list error shows a fixed message and Try again', (
      tester,
    ) async {
      final subs = table()..staffFailure = const ForbiddenFailure();
      final app = appFor(lecturerOf('o1'), submissions: subs);
      await app.pump(tester, _url);
      expect(
        find.text('You do not have permission to do this.'),
        findsOneWidget,
      );
      subs.staffFailure = null;
      await tapVisible(tester, find.text('Try again'));
      expect(find.text('Bob Builder'), findsOneWidget);
    });
  });

  group('role gating (guidelines section 20)', () {
    testWidgets('a TA has NO Publish and NO Publish all button', (
      tester,
    ) async {
      final app = appFor(taOf('o1'), roles: const ['TA']);
      await app.pump(tester, _url);
      // The page is there and the table has a draft row.
      expect(find.text('Alice <b>Student</b>'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
      // No Publish control of any kind is in the tree.
      expect(find.text('Publish'), findsNothing);
      expect(find.text('Publish all drafts'), findsNothing);
      expect(find.byIcon(Icons.publish), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Publish'), findsNothing);
      // The publish ViewModels were never even created.
      final container = app.container(tester);
      expect(
        container.exists(gradePublishViewModelProvider('o1', 'a1')),
        isFalse,
      );
      expect(
        container.exists(draftCountViewModelProvider('o1', 'a1')),
        isFalse,
      );
      // A TA can grade.
      expect(find.byIcon(Icons.edit_note), findsNWidgets(2));
    });

    testWidgets('a Lecturer has Publish all only (no per-row Publish), off '
        'while a submission has no grade', (tester) async {
      final app = appFor(lecturerOf('o1'));
      await app.pump(tester, _url);
      expect(find.widgetWithText(FilledButton, 'Publish'), findsNothing);
      expect(find.text('Publish all drafts'), findsOneWidget);
      // The table has an ungraded row, so Publish all is disabled with a
      // reason.
      final all = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      expect(all.onPressed, isNull);
      expect(
        find.text(
          '1 submission has no grade yet. Grade every submission, then '
          'publish all.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a Course Director sees no edit and no publish control', (
      tester,
    ) async {
      final subs = table();
      final app = StudentApp(
        user: directorUser(),
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        assignments: FakeAssignmentRepository([assignment('a1')]),
        submissions: subs,
        grades: FakeGradeRepository(const [], linked: subs),
      );
      await app.pump(tester, _url);
      // The read-only table and its downloads are there.
      expect(find.text('Bob Builder'), findsOneWidget);
      expect(find.text('Download'), findsNWidgets(3));
      expect(find.text('Draft'), findsOneWidget);
      // No editor, no publish, no note.
      expect(find.text('Edit grade'), findsNothing);
      expect(find.text('Publish'), findsNothing);
      expect(find.text('Publish all drafts'), findsNothing);
      expect(find.byIcon(Icons.edit_note), findsNothing);
      expect(find.byIcon(Icons.publish), findsNothing);
      expect(
        find.text(
          'Published grades can only be changed by the Course Director.',
        ),
        findsNothing,
      );
    });

    for (final role in [('TA', true), ('Lecturer', false)]) {
      testWidgets('a published row has no editor for a ${role.$1}', (
        tester,
      ) async {
        final subs = FakeSubmissionRepository()
          ..staffItems = [staffSubmission('s2', grade: published)];
        final app = appFor(
          role.$2 ? taOf('o1') : lecturerOf('o1'),
          submissions: subs,
          roles: [role.$1],
        );
        await app.pump(tester, _url);
        expect(find.text('Published'), findsOneWidget);
        expect(find.text('Edit grade'), findsNothing);
        expect(find.byIcon(Icons.edit_note), findsNothing);
        expect(find.text('Publish'), findsNothing);
        expect(
          find.text(
            'Published grades can only be changed by the Course Director.',
          ),
          findsOneWidget,
        );
      });
    }
  });

  group('grade editor', () {
    Future<StudentApp> open(WidgetTester tester, {bool draft = true}) async {
      final subs = FakeSubmissionRepository()
        ..staffItems = [
          staffSubmission(
            's1',
            grade: draft
                ? submissionGrade('s1', mark: 60, feedback: 'ok')
                : null,
          ),
        ];
      final app = appFor(taOf('o1'), submissions: subs, roles: const ['TA']);
      await app.pump(tester, _url);
      expect(find.text('Edit grade'), draft ? findsOneWidget : findsNothing);
      await tapVisible(tester, find.byIcon(Icons.edit_note));
      return app;
    }

    testWidgets('a draft is shown in the editor, Save sends {mark, feedback}', (
      tester,
    ) async {
      final app = await open(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      final grades = app.grades as FakeGradeRepository;
      expect(find.text('Grade: Alice Student'), findsOneWidget);
      // The draft is pre-filled.
      expect(
        tester.widget<TextFormField>(field('Mark')).controller?.text,
        '60',
      );
      await tester.enterText(field('Mark'), '87.5');
      await tester.enterText(field('Feedback (optional)'), '  Nice work  ');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(grades.saved.single.submissionId, 's1');
      expect(grades.saved.single.input.mark, 87.5);
      expect(grades.saved.single.input.feedback, 'Nice work');
      // The dialog closed, the table reloaded.
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Grade saved.'), findsOneWidget);
      expect(find.text('87.5 / 100'), findsOneWidget);
    });

    testWidgets('a mark above the maximum shows an error and sends nothing', (
      tester,
    ) async {
      final app = await open(tester, draft: false);
      final grades = app.grades as FakeGradeRepository;
      await tester.enterText(field('Mark'), '100.5');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Must be between 0 and 100'), findsOneWidget);
      expect(grades.saved, isEmpty);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.enterText(field('Mark'), '5.123');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('At most 2 decimal places'), findsOneWidget);
      await tester.enterText(field('Mark'), '');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a number'), findsOneWidget);
    });

    testWidgets(
      'the mark field has a decimal keyboard and the feedback limit',
      (tester) async {
        await open(tester, draft: false);
        final mark = tester.widget<TextField>(
          find.descendant(of: field('Mark'), matching: find.byType(TextField)),
        );
        expect(
          mark.keyboardType,
          const TextInputType.numberWithOptions(decimal: true),
        );
        final feedback = tester.widget<TextField>(
          find.descendant(
            of: field('Feedback (optional)'),
            matching: find.byType(TextField),
          ),
        );
        expect(feedback.maxLength, 4000);
        expect(feedback.maxLines, greaterThan(1));
      },
    );

    testWidgets('a server 400 shows the field error under the mark', (
      tester,
    ) async {
      final app = await open(tester, draft: false);
      (app.grades as FakeGradeRepository).saveFailure = const ValidationFailure(
        {
          'mark': ['The mark is not allowed.'],
        },
      );
      await tester.enterText(field('Mark'), '5');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('The mark is not allowed.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('409 grade.published_locked: message, closes, reloads', (
      tester,
    ) async {
      final app = await open(tester);
      final subs = app.submissions as FakeSubmissionRepository;
      final grades = app.grades as FakeGradeRepository
        ..saveFailure = const ConflictFailure(code: 'grade.published_locked');
      // The grade was published by someone else meanwhile.
      subs.staffItems = [
        staffSubmission(
          's1',
          grade: submissionGrade('s1', status: GradeStatus.published),
        ),
      ];
      await tester.enterText(field('Mark'), '5');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(grades.saved, hasLength(1));
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.text(
          'This grade is already published and can no longer be changed here.',
        ),
        findsOneWidget,
      );
      // After the reload the row is read-only.
      expect(find.text('Edit grade'), findsNothing);
      expect(find.text('Published'), findsOneWidget);
    });

    testWidgets('Save is disabled while the request runs', (tester) async {
      final app = await open(tester);
      final grades = app.grades as FakeGradeRepository;
      final gate = Completer<void>();
      grades.gate = gate.future;
      await tester.enterText(field('Mark'), '5');
      await tester.tap(dialogButton('Save'));
      await tester.pump();
      await tester.pump();
      final saving = tester.widget<FilledButton>(dialogButton('Saving…'));
      expect(saving.onPressed, isNull);
      expect(grades.saved, hasLength(1));
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(grades.saved, hasLength(1));
    });

    testWidgets('Cancel closes without a request', (tester) async {
      final app = await open(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect((app.grades as FakeGradeRepository).saved, isEmpty);
    });
  });

  group('publishing (Lecturer)', () {
    FakeSubmissionRepository drafts(int n, {int published = 0}) =>
        FakeSubmissionRepository()
          ..staffItems = [
            for (var i = 0; i < n; i++)
              staffSubmission('d$i', grade: submissionGrade('d$i')),
            for (var i = 0; i < published; i++)
              staffSubmission(
                'p$i',
                grade: submissionGrade('p$i', status: GradeStatus.published),
              ),
          ];

    testWidgets('there is no per-row Publish button, not even for a Lecturer', (
      tester,
    ) async {
      final app = appFor(
        lecturerOf('o1'),
        submissions: drafts(2, published: 1),
      );
      await app.pump(tester, _url);
      expect(find.widgetWithText(FilledButton, 'Publish'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Publish'), findsNothing);
      expect(find.byIcon(Icons.publish), findsOneWidget);
      // Only "Publish all drafts" publishes.
      expect(
        find.widgetWithText(FilledButton, 'Publish all drafts'),
        findsOneWidget,
      );
    });

    testWidgets('Publish all is disabled with a reason while a submission has '
        'no grade', (tester) async {
      final subs = FakeSubmissionRepository()
        ..staffItems = [
          staffSubmission('s1', grade: submissionGrade('s1')),
          staffSubmission('s2'),
          staffSubmission('s3'),
        ];
      final app = appFor(lecturerOf('o1'), submissions: subs);
      final grades = app.grades as FakeGradeRepository;
      await app.pump(tester, _url);
      final all = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      expect(all.onPressed, isNull);
      expect(
        find.text(
          '2 submissions have no grade yet. Grade every submission, then '
          'publish all.',
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.widgetWithText(FilledButton, 'Publish all drafts'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(grades.publishAllCalls, 0);
    });

    testWidgets('the reason uses the singular for one submission', (
      tester,
    ) async {
      final subs = FakeSubmissionRepository()
        ..staffItems = [
          staffSubmission('s1', grade: submissionGrade('s1')),
          staffSubmission('s2'),
        ];
      final app = appFor(lecturerOf('o1'), submissions: subs);
      await app.pump(tester, _url);
      expect(
        find.text(
          '1 submission has no grade yet. Grade every submission, then '
          'publish all.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Publish all turns on once the last submission is graded', (
      tester,
    ) async {
      final subs = FakeSubmissionRepository()
        ..staffItems = [
          staffSubmission('s1', grade: submissionGrade('s1')),
          staffSubmission('s2'),
        ];
      final app = appFor(lecturerOf('o1'), submissions: subs);
      await app.pump(tester, _url);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Publish all drafts'),
            )
            .onPressed,
        isNull,
      );
      // The Lecturer grades the last one (the draft editor).
      await tapVisible(tester, find.widgetWithText(TextButton, 'Grade'));
      await tester.enterText(field('Mark'), '60');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('no grade yet'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Publish all drafts'),
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('409 grade.ungraded_submissions shows a clear message', (
      tester,
    ) async {
      final app = appFor(lecturerOf('o1'), submissions: drafts(2));
      (app.grades as FakeGradeRepository).publishAllFailure =
          const ConflictFailure(code: 'grade.ungraded_submissions');
      await app.pump(tester, _url);
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      await tester.tap(dialogButton('Publish'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Some submissions have no grade yet. Grade every submission, then '
          'publish all.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Publish all states the count, then shows the response count', (
      tester,
    ) async {
      final subs = drafts(3, published: 1);
      final app = appFor(lecturerOf('o1'), submissions: subs);
      final grades = app.grades as FakeGradeRepository;
      await app.pump(tester, _url);
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      expect(find.text('Publish all drafts?'), findsOneWidget);
      expect(
        find.text('Publish 3 draft grades? Students will see them.'),
        findsOneWidget,
      );
      // Cancel sends nothing.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(grades.publishAllCalls, 0);
      // Confirm.
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      await tester.tap(dialogButton('Publish'));
      await tester.pumpAndSettle();
      expect(grades.publishAllCalls, 1);
      expect(find.text('Published 3 grades.'), findsOneWidget);
      // All rows are published, so there is nothing left to publish.
      expect(find.text('Draft'), findsNothing);
      final all = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      expect(all.onPressed, isNull);
    });

    testWidgets('one draft is worded in the singular', (tester) async {
      final app = appFor(lecturerOf('o1'), submissions: drafts(1));
      await app.pump(tester, _url);
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      expect(
        find.text('Publish 1 draft grade? Students will see them.'),
        findsOneWidget,
      );
    });

    testWidgets('Publish all is disabled when there are 0 drafts', (
      tester,
    ) async {
      final app = appFor(
        lecturerOf('o1'),
        submissions: drafts(0, published: 2),
      );
      await app.pump(tester, _url);
      final all = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      expect(all.onPressed, isNull);
      // Tapping does nothing: no dialog, no request.
      await tester.tap(
        find.widgetWithText(FilledButton, 'Publish all drafts'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect((app.grades as FakeGradeRepository).publishAllCalls, 0);
    });

    testWidgets('the count is bounded: "at least N" past 10 pages', (
      tester,
    ) async {
      final subs = drafts(1050);
      final app = appFor(lecturerOf('o1'), submissions: subs);
      await app.pump(tester, _url);
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      expect(
        find.text(
          'Publish at least 1000 draft grades? Students will see them.',
        ),
        findsOneWidget,
      );
      // 10 pages of 100 for the count (twice: on load and before the dialog),
      // plus the table page of 20.
      expect(subs.staffCalls.where((c) => c == '10 100'), hasLength(2));
      expect(subs.staffCalls.where((c) => c == '11 100'), isEmpty);
    });

    testWidgets('a failed publish all shows a fixed message', (tester) async {
      final app = appFor(lecturerOf('o1'), submissions: drafts(2));
      (app.grades as FakeGradeRepository).publishAllFailure =
          const NotFoundFailure();
      await app.pump(tester, _url);
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      await tester.tap(dialogButton('Publish'));
      await tester.pumpAndSettle();
      expect(
        find.text('This item was not found or you do not have access to it.'),
        findsOneWidget,
      );
    });

    testWidgets('the button waits while a publish runs', (tester) async {
      final subs = drafts(2);
      final app = appFor(lecturerOf('o1'), submissions: subs);
      final grades = app.grades as FakeGradeRepository;
      await app.pump(tester, _url);
      final gate = Completer<void>();
      grades.gate = gate.future;
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      await tester.tap(dialogButton('Publish'));
      // Let the dialog finish closing (its own button is gone then).
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final all = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Publish all drafts'),
      );
      expect(all.onPressed, isNull);
      gate.complete();
      await tester.pumpAndSettle();
    });
  });

  group('responsive layout', () {
    for (final width in [360.0, 1280.0]) {
      testWidgets('the submissions page has no overflow at $width', (
        tester,
      ) async {
        final subs = FakeSubmissionRepository()
          ..staffItems = [
            staffSubmission(
              's1',
              studentName: 'A very long student name ' * 5,
              filename: '${'long-file-name-' * 8}.pdf',
              isLate: true,
              grade: submissionGrade('s1'),
            ),
            staffSubmission('s2', grade: published),
          ];
        final app = appFor(lecturerOf('o1'), submissions: subs);
        await app.pump(tester, _url, width: width);
        expect(tester.takeException(), isNull);
        expect(find.text('Publish all drafts'), findsOneWidget);
      });
    }
  });
}
