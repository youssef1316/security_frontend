import 'dart:async';
import 'dart:typed_data';

// The test needs the XFile type of PlatformFile (a transitive package).
// ignore: depend_on_referenced_packages
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/ui/widgets/file_pick_field.dart';
import 'package:frontend/core/utils/date_format.dart';
import 'package:frontend/features/submissions/domain/entities/upload_file.dart';
import 'package:frontend/features/submissions/presentation/viewmodels/submit_view_model.dart';
import 'package:frontend/features/submissions/presentation/widgets/submit_form.dart';

import '../student_support.dart';

/// A picked file for tests (PlatformFile is a `base` class).
base class FakePickedFile extends PlatformFile {
  FakePickedFile(this.name, this._bytes);

  @override
  final String name;
  final Uint8List _bytes;

  @override
  Uri get uri => Uri.parse('memory://$name');

  @override
  XFile get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => _bytes.length;

  @override
  Future<int?> length() async => _bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(_bytes);
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

FilledButton submitButton(WidgetTester tester) => tester.widget<FilledButton>(
  find.descendant(
    of: find.byType(SubmitForm),
    matching: find.byType(FilledButton),
  ),
);

void main() {
  final due = DateTime.utc(2026, 12, 1, 12);
  const beforeDue = Duration(days: -3);
  const afterDue = Duration(days: 2);
  const completedText = 'This course is completed. You can no longer submit.';
  const notFound = 'This item was not found or you do not have access to it.';

  StudentApp studentApp({
    bool readOnly = false,
    Duration fromDue = beforeDue,
    String? instructions = 'Write 500 words.',
    FakeSubmissionRepository? submissions,
  }) => StudentApp(
    now: due.add(fromDue),
    offerings: FakeOfferingRepository(
      student: [offering('o1', readOnly: readOnly)],
    ),
    assignments: FakeAssignmentRepository([
      assignment('a1', dueAt: due, instructions: instructions),
    ]),
    submissions: submissions,
  );

  group('AssignmentsPage', () {
    testWidgets('lists title, due date, max mark and an Overdue chip', (
      tester,
    ) async {
      final app = StudentApp(
        now: DateTime.utc(2026, 11, 22, 12),
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        assignments: FakeAssignmentRepository([
          assignment('a1', title: 'Future work', dueAt: due, maxMark: 87.5),
          assignment(
            'a2',
            title: 'Past work',
            dueAt: DateTime.utc(2026, 11, 1, 9),
            maxMark: 100,
          ),
        ]),
      );
      await app.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('Future work'), findsOneWidget);
      expect(find.text('Past work'), findsOneWidget);
      expect(find.text(formatDateTime(due)), findsOneWidget);
      expect(find.text('87.5'), findsOneWidget);
      expect(find.text('100'), findsOneWidget);
      // Only the assignment whose due date has passed is "Overdue".
      expect(find.text('Overdue'), findsOneWidget);
    });

    testWidgets('opening an assignment shows its detail', (tester) async {
      final app = studentApp();
      await app.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.text('Open'));
      expect(app.location, '/offerings/o1/assignments/a1');
      expect(find.text('Write 500 words.'), findsOneWidget);
    });

    testWidgets('empty list has a text', (tester) async {
      final app = StudentApp(
        offerings: FakeOfferingRepository(student: [offering('o1')]),
      );
      await app.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('No assignments in this week.'), findsOneWidget);
    });
  });

  group('AssignmentDetailPage', () {
    testWidgets('shows title, instructions as plain text, due and max mark', (
      tester,
    ) async {
      final app = studentApp(instructions: '<b>x</b> http://evil.example');
      await app.pump(tester, '/offerings/o1/assignments/a1');
      expect(find.text('Essay'), findsOneWidget);
      expect(find.text('<b>x</b> http://evil.example'), findsOneWidget);
      expect(find.text('Due: ${formatDateTime(due)}'), findsOneWidget);
      expect(find.text('Maximum mark: 100'), findsOneWidget);
      expect(find.text('Overdue'), findsNothing);
      expect(find.text('CS101 · Intro to Security'), findsOneWidget);
    });

    testWidgets('missing instructions show a fixed text', (tester) async {
      final app = studentApp(instructions: null);
      await app.pump(tester, '/offerings/o1/assignments/a1');
      expect(find.text('No instructions.'), findsOneWidget);
    });

    testWidgets('an assignment on page 2 of the list is found', (tester) async {
      final repo = FakeAssignmentRepository([
        for (var i = 0; i < 150; i++) assignment('a$i', title: 'Work $i'),
      ]);
      final app = StudentApp(
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        assignments: repo,
      );
      await app.pump(tester, '/offerings/o1/assignments/a120');
      expect(find.text('Work 120'), findsOneWidget);
      expect(repo.pages, [1, 2]);
    });

    testWidgets('an unknown assignment is "not found"', (tester) async {
      final app = studentApp();
      await app.pump(tester, '/offerings/o1/assignments/zzz');
      expect(find.text(notFound), findsOneWidget);
      expect(find.byType(SubmitForm), findsNothing);
    });

    testWidgets('a student with an active enrolment sees the submit form', (
      tester,
    ) async {
      final app = studentApp();
      await app.pump(tester, '/offerings/o1/assignments/a1');
      expect(find.byType(SubmitForm), findsOneWidget);
      expect(find.byType(FilePickField), findsOneWidget);
      expect(find.text('Submit'), findsOneWidget);
      expect(submitButton(tester).onPressed, isNotNull);
      expect(find.text(completedText), findsNothing);
      expect(find.text('My attempts for this assignment'), findsOneWidget);
    });

    testWidgets('a completed enrolment: no form, a text instead', (
      tester,
    ) async {
      final app = studentApp(
        readOnly: true,
        submissions: FakeSubmissionRepository([submission('s1')]),
      );
      await app.pump(tester, '/offerings/o1/assignments/a1');
      expect(find.byType(SubmitForm), findsNothing);
      expect(find.byType(FilePickField), findsNothing);
      expect(find.text('Submit'), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.text(completedText), findsOneWidget);
      expect(find.text('Read-only'), findsOneWidget);
      // The attempts can still be read and downloaded.
      expect(find.text('essay.pdf'), findsOneWidget);
    });

    testWidgets('staff get no student actions here', (tester) async {
      final app = StudentApp(
        user: staffUser('o1'),
        offerings: FakeOfferingRepository(staff: [offering('o1')]),
        assignments: FakeAssignmentRepository([assignment('a1')]),
      );
      await app.pump(tester, '/offerings/o1/assignments/a1');
      expect(find.text('Essay'), findsOneWidget);
      expect(find.byType(SubmitForm), findsNothing);
      expect(find.text('My attempts for this assignment'), findsNothing);
      expect(find.text(completedText), findsNothing);
    });

    testWidgets('the late warning appears only after the due date', (
      tester,
    ) async {
      const warning = 'This submission will be marked late.';
      final before = studentApp();
      await before.pump(tester, '/offerings/o1/assignments/a1');
      expect(find.text(warning), findsNothing);

      final after = studentApp(fromDue: afterDue);
      await after.pump(tester, '/offerings/o1/assignments/a1');
      expect(find.text(warning), findsOneWidget);
      // The Overdue chip says the same in the header.
      expect(find.text('Overdue'), findsOneWidget);
    });

    testWidgets('the attempts list has Download with the right path', (
      tester,
    ) async {
      final app = studentApp(
        submissions: FakeSubmissionRepository([
          submission('s1', attempt: 1),
          submission('s2', attempt: 2, filename: '<i>v2</i>.pdf', isLate: true),
          submission('other', assignmentId: 'a9', filename: 'other.pdf'),
        ]),
      );
      await app.pump(tester, '/offerings/o1/assignments/a1');
      expect(find.text('essay.pdf'), findsOneWidget);
      expect(find.text('<i>v2</i>.pdf'), findsOneWidget);
      expect(find.text('other.pdf'), findsNothing);
      expect(find.text('Late'), findsOneWidget);
      // Newest attempt first.
      await tapVisible(tester, find.text('Download').first);
      expect(app.downloads, ['/api/student/submissions/s2/download']);
    });

    testWidgets('Submit is disabled while uploading and shows progress', (
      tester,
    ) async {
      final gate = Completer<void>();
      final repo = FakeSubmissionRepository()
        ..onSubmit = (call, progress) async {
          progress?.call(5, 10);
          await gate.future;
          return Ok(
            submission('s9', attempt: 1, filename: call.filename, isLate: true),
          );
        };
      final app = studentApp(submissions: repo);
      await app.pump(tester, '/offerings/o1/assignments/a1');
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SubmitForm)),
      );
      final vm = container.read(submitViewModelProvider('o1', 'a1').notifier);
      final running = vm.submit(
        UploadFile(
          name: 'essay.pdf',
          size: 4,
          readBytes: () async => Uint8List.fromList([1, 2, 3, 4]),
        ),
        readOnly: false,
      );
      await tester.pump();
      await tester.pump();

      expect(submitButton(tester).onPressed, isNull);
      expect(find.text('Uploading…'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 0.5);
      final picker = tester.widget<FilePickField>(find.byType(FilePickField));
      expect(picker.enabled, isFalse);

      gate.complete();
      await running;
      await tester.pumpAndSettle();
      expect(submitButton(tester).onPressed, isNotNull);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      // The receipt.
      expect(find.text('Submission received'), findsOneWidget);
      expect(find.text('Attempt:'), findsOneWidget);
      expect(find.text('1'), findsWidgets);
      expect(find.text('Late'), findsWidgets);
      expect(find.text('SHA-256:'), findsNothing);
      expect(find.text('0123456789ab'), findsNothing);
      expect(find.byTooltip('Copy SHA-256'), findsNothing);
    });

    testWidgets('choosing a file and pressing Submit shows the receipt', (
      tester,
    ) async {
      final repo = FakeSubmissionRepository();
      final app = studentApp(submissions: repo);
      await app.pump(tester, '/offerings/o1/assignments/a1');

      // Pressing Submit with no file says so and sends nothing.
      await tapVisible(tester, find.text('Submit'));
      expect(find.text('Choose a file.'), findsOneWidget);
      expect(repo.uploads, isEmpty);

      // The picker reports a file (the browser dialog cannot run in a test).
      tester
          .widget<FilePickField>(find.byType(FilePickField))
          .onChanged(
            FakePickedFile('report.pdf', Uint8List.fromList([37, 80, 68, 70])),
          );
      await tester.pump();
      await tapVisible(tester, find.text('Submit'));

      expect(repo.uploads, hasLength(1));
      expect(repo.uploads.single.filename, 'report.pdf');
      expect(repo.uploads.single.bytes, [37, 80, 68, 70]);
      expect(repo.uploads.single.assignmentId, 'a1');
      expect(find.text('Submission received'), findsOneWidget);
      expect(find.text('report.pdf'), findsWidgets);
      // The new attempt is also in the list below.
      expect(find.text('My attempts for this assignment'), findsOneWidget);
    });

    testWidgets('an upload code is shown under the file field', (tester) async {
      final repo = FakeSubmissionRepository()
        ..onSubmit = (call, progress) async => const Err(
          ValidationFailure({
            'file': ['raw'],
          }, code: 'upload.signature_mismatch'),
        );
      final app = studentApp(submissions: repo);
      await app.pump(tester, '/offerings/o1/assignments/a1');
      tester
          .widget<FilePickField>(find.byType(FilePickField))
          .onChanged(FakePickedFile('a.pdf', Uint8List.fromList([1])));
      await tester.pump();
      await tapVisible(tester, find.text('Submit'));
      expect(
        find.text('The file content does not match its type.'),
        findsOneWidget,
      );
      expect(find.text('raw'), findsNothing);
      expect(find.text('Submission received'), findsNothing);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders without overflow at $width', (tester) async {
        final app = StudentApp(
          now: due.add(afterDue),
          offerings: FakeOfferingRepository(
            student: [offering('o1', title: 'A long title ' * 8)],
          ),
          assignments: FakeAssignmentRepository([
            assignment(
              'a1',
              title: 'T' * 100,
              dueAt: due,
              instructions: 'word ' * 200,
            ),
          ]),
          submissions: FakeSubmissionRepository([
            submission('s1', filename: '${'f' * 90}.pdf', isLate: true),
          ]),
        );
        await app.pump(tester, '/offerings/o1/assignments/a1', width: width);
        expect(tester.takeException(), isNull);
        await app.pump(tester, '/offerings/o1/weeks/general', width: width);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
