import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/features/courses/presentation/widgets/date_time_field.dart';

import '../student_support.dart';
import 'staff_support.dart';

/// Regression tests for the stuck-Save bug: a server field error was passed
/// to `forceErrorText`, so `FormState.validate()` kept failing after the user
/// corrected the value. Now changing a field clears its server error, and the
/// next Save sends a second request.

StudentApp _app({
  FakeMaterialRepository? materials,
  FakeAssignmentRepository? assignments,
  FakeOfferingAnnouncementRepository? announcements,
  FakeSubmissionRepository? submissions,
  FakeGradeRepository? grades,
}) => StudentApp(
  user: lecturerOf('o1'),
  now: DateTime.utc(2026, 11, 22, 12),
  offerings: staffOfferings(),
  materials: materials,
  assignments:
      assignments ??
      FakeAssignmentRepository([
        assignment('a1', title: 'Essay', maxMark: 100),
      ]),
  offeringAnnouncements: announcements,
  submissions: submissions,
  grades: grades,
);

Future<void> _pickDateTime(WidgetTester tester, Finder field) async {
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('grade editor: editing the mark clears the server error, then '
      'Save sends again', (tester) async {
    final subs = FakeSubmissionRepository()
      ..staffItems = [staffSubmission('s1')];
    final grades = FakeGradeRepository(const [], linked: subs)
      ..saveFailure = const ValidationFailure({
        'mark': ['The mark is not allowed.'],
        'feedback': ['Feedback is not allowed.'],
      });
    final app = _app(submissions: subs, grades: grades);
    await app.pump(tester, '/offerings/o1/assignments/a1/submissions');
    await tapVisible(tester, find.byIcon(Icons.edit_note));
    await tester.enterText(field('Mark'), '5');
    await tester.enterText(field('Feedback (optional)'), 'x');
    await tester.tap(dialogButton('Save'));
    await tester.pumpAndSettle();
    expect(find.text('The mark is not allowed.'), findsOneWidget);
    expect(find.text('Feedback is not allowed.'), findsOneWidget);
    expect(grades.saved, hasLength(1));

    // Only the edited field loses its error.
    await tester.enterText(field('Mark'), '6');
    await tester.pumpAndSettle();
    expect(find.text('The mark is not allowed.'), findsNothing);
    expect(find.text('Feedback is not allowed.'), findsOneWidget);
    await tester.enterText(field('Feedback (optional)'), 'y');
    await tester.pumpAndSettle();
    expect(find.text('Feedback is not allowed.'), findsNothing);

    grades.saveFailure = null;
    await tester.tap(dialogButton('Save'));
    await tester.pumpAndSettle();
    expect(grades.saved, hasLength(2));
    expect(grades.saved.last.input.mark, 6);
    expect(find.byType(AlertDialog), findsNothing);
  });

  group('assignment form', () {
    Future<(StudentApp, FakeAssignmentRepository)> open(
      WidgetTester tester,
    ) async {
      final repo = FakeAssignmentRepository([])
        ..saveFailure = const ValidationFailure({
          'title': ['That title is not allowed.'],
          'dueAt': ['That due date is not allowed.'],
          'maxMark': ['That mark is not allowed.'],
        });
      final app = _app(assignments: repo);
      await app.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.text('New assignment'));
      await tester.enterText(field('Title'), 'x');
      await _pickDateTime(tester, find.byType(DateTimeField));
      await tester.enterText(field('Maximum mark'), '10');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      return (app, repo);
    }

    testWidgets('editing each field clears its error, then Save sends again', (
      tester,
    ) async {
      final (_, repo) = await open(tester);
      expect(find.text('That title is not allowed.'), findsOneWidget);
      expect(find.text('That due date is not allowed.'), findsOneWidget);
      expect(find.text('That mark is not allowed.'), findsOneWidget);
      expect(repo.created, hasLength(1));

      await tester.enterText(field('Title'), 'y');
      await tester.pumpAndSettle();
      expect(find.text('That title is not allowed.'), findsNothing);
      expect(find.text('That due date is not allowed.'), findsOneWidget);
      await tester.enterText(field('Maximum mark'), '11');
      await tester.pumpAndSettle();
      expect(find.text('That mark is not allowed.'), findsNothing);
      await _pickDateTime(tester, find.byType(DateTimeField));
      expect(find.text('That due date is not allowed.'), findsNothing);

      repo.saveFailure = null;
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(repo.created, hasLength(2));
      expect(repo.created.last.title, 'y');
      expect(repo.created.last.maxMark, 11);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('the instructions error clears when they are edited', (
      tester,
    ) async {
      final repo = FakeAssignmentRepository([])
        ..saveFailure = const ValidationFailure({
          'instructions': ['Those instructions are not allowed.'],
        });
      final app = _app(assignments: repo);
      await app.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.text('New assignment'));
      await tester.enterText(field('Title'), 'x');
      await _pickDateTime(tester, find.byType(DateTimeField));
      await tester.enterText(field('Maximum mark'), '10');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Those instructions are not allowed.'), findsOneWidget);
      await tester.enterText(field('Instructions (optional)'), 'fixed');
      await tester.pumpAndSettle();
      expect(find.text('Those instructions are not allowed.'), findsNothing);
      repo.saveFailure = null;
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(repo.created, hasLength(2));
    });
  });

  testWidgets('announcement form: editing clears the server error, then Post '
      'sends again', (tester) async {
    final repo = FakeOfferingAnnouncementRepository([])
      ..createFailure = const ValidationFailure({
        'title': ['That title is not allowed.'],
        'body': ['That message is not allowed.'],
      });
    final app = _app(announcements: repo);
    await app.pump(tester, '/offerings/o1/announcements');
    await tapVisible(tester, find.text('New announcement'));
    await tester.enterText(field('Title'), 'x');
    await tester.enterText(field('Message'), 'y');
    await tester.tap(dialogButton('Post'));
    await tester.pumpAndSettle();
    expect(find.text('That title is not allowed.'), findsOneWidget);
    expect(find.text('That message is not allowed.'), findsOneWidget);
    expect(repo.created, hasLength(1));

    await tester.enterText(field('Title'), 'x2');
    await tester.pumpAndSettle();
    expect(find.text('That title is not allowed.'), findsNothing);
    expect(find.text('That message is not allowed.'), findsOneWidget);
    await tester.enterText(field('Message'), 'y2');
    await tester.pumpAndSettle();
    expect(find.text('That message is not allowed.'), findsNothing);

    repo.createFailure = null;
    await tester.tap(dialogButton('Post'));
    await tester.pumpAndSettle();
    expect(repo.created, hasLength(2));
    expect(repo.created.last, ('x2', 'y2'));
    expect(find.byType(AlertDialog), findsNothing);
  });

  group('material upload', () {
    testWidgets('editing the title and the date clears their errors, then '
        'Upload sends again', (tester) async {
      var calls = 0;
      final repo = FakeMaterialRepository([])
        ..onUpload = (call, _) async {
          calls++;
          return calls == 1
              ? const Err(
                  ValidationFailure({
                    'title': ['That title is not allowed.'],
                    'visibleFrom': ['That date is not allowed.'],
                  }),
                )
              : Ok(material('m9', title: 'Done'));
        };
      final app = _app(materials: repo);
      await app.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.text('Upload material'));
      await tester.enterText(field('Title (optional)'), 'x');
      await _pickDateTime(tester, find.byType(DateTimeField));
      pickFile(tester, 'week1.pdf');
      await tester.pump();
      await tester.tap(dialogButton('Upload'));
      await tester.pumpAndSettle();
      expect(find.text('That title is not allowed.'), findsOneWidget);
      expect(find.text('That date is not allowed.'), findsOneWidget);
      expect(repo.uploads, hasLength(1));

      await tester.enterText(field('Title (optional)'), 'x2');
      await tester.pumpAndSettle();
      expect(find.text('That title is not allowed.'), findsNothing);
      expect(find.text('That date is not allowed.'), findsOneWidget);
      await _pickDateTime(tester, find.byType(DateTimeField));
      expect(find.text('That date is not allowed.'), findsNothing);

      await tester.tap(dialogButton('Upload'));
      await tester.pumpAndSettle();
      expect(repo.uploads, hasLength(2));
      expect(repo.uploads.last.title, 'x2');
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('choosing another file clears the file error, then Upload '
        'sends again', (tester) async {
      var calls = 0;
      final repo = FakeMaterialRepository([])
        ..onUpload = (call, _) async {
          calls++;
          return calls == 1
              ? const Err(
                  ValidationFailure({
                    'file': ['raw'],
                  }, code: 'upload.signature_mismatch'),
                )
              : Ok(material('m9', title: 'Done'));
        };
      final app = _app(materials: repo);
      await app.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.text('Upload material'));
      pickFile(tester, 'week1.pdf');
      await tester.pump();
      await tester.tap(dialogButton('Upload'));
      await tester.pumpAndSettle();
      expect(
        find.text('The file content does not match its type.'),
        findsOneWidget,
      );
      pickFile(tester, 'week2.pdf');
      await tester.pump();
      expect(
        find.text('The file content does not match its type.'),
        findsNothing,
      );
      await tester.tap(dialogButton('Upload'));
      await tester.pumpAndSettle();
      expect(repo.uploads, hasLength(2));
      expect(repo.uploads.last.filename, 'week2.pdf');
    });
  });
}
