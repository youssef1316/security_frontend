import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/utils/date_format.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:frontend/features/courses/domain/entities/course_material.dart';
import 'package:frontend/features/courses/presentation/widgets/date_time_field.dart';

import '../student_support.dart';
import 'staff_support.dart';

const notFound = 'This item was not found or you do not have access to it.';

CourseMaterial hiddenMaterial() => CourseMaterial(
  id: 'm2',
  offeringId: 'o1',
  title: 'Secret exam notes',
  contentType: 'application/pdf',
  sizeBytes: 100,
  sha256: 'ff' * 32,
  visibleFrom: DateTime.utc(2026, 12, 20, 9),
  createdAt: DateTime.utc(2026, 11, 1),
);

StudentApp app({
  required AppUser user,
  FakeMaterialRepository? materials,
  FakeAssignmentRepository? assignments,
  FakeOfferingAnnouncementRepository? announcements,
  List<String> roles = const ['Lecturer'],
}) => StudentApp(
  user: user,
  now: DateTime.utc(2026, 11, 22, 12),
  offerings: staffOfferings(roles: roles),
  materials: materials,
  assignments: assignments,
  offeringAnnouncements: announcements,
);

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

void main() {
  group('TeachingOfferingsPage', () {
    StudentApp teaching() => StudentApp(
      user: lecturerOf('o1'),
      offerings: FakeOfferingRepository(
        staff: [
          offering('o1', roles: const ['TA']),
          offering(
            'o2',
            code: 'CS202',
            title: 'Networks <i>2</i>',
            roles: const ['Lecturer', 'TA'],
          ),
        ],
      ),
    );

    testWidgets('lists the offerings with a role chip per role', (
      tester,
    ) async {
      final a = teaching();
      await a.pump(tester, '/staff/offerings');
      expect(find.text('Teaching offerings'), findsWidgets);
      expect(find.text('CS101'), findsOneWidget);
      expect(find.text('CS202'), findsOneWidget);
      expect(find.text('Networks <i>2</i>'), findsOneWidget);
      expect(find.text('2026/27'), findsNWidgets(2));
      expect(find.text('TA'), findsNWidgets(2));
      expect(find.text('Lecturer'), findsOneWidget);
      // The newest global announcements are above the list.
      expect(find.text('Latest announcements'), findsOneWidget);
    });

    testWidgets('a tap opens the weeks of the offering', (tester) async {
      final a = teaching();
      await a.pump(tester, '/staff/offerings');
      await tapVisible(tester, find.text('Open').first);
      expect(a.location, '/offerings/o1/weeks');
    });

    testWidgets('an empty list has a text', (tester) async {
      final a = StudentApp(
        user: lecturerOf('o1'),
        offerings: FakeOfferingRepository(),
      );
      await a.pump(tester, '/staff/offerings');
      expect(
        find.text('You do not teach any course right now.'),
        findsOneWidget,
      );
    });

    testWidgets('a failure shows a fixed message and Try again', (
      tester,
    ) async {
      final repo = FakeOfferingRepository(failure: const ForbiddenFailure());
      final a = StudentApp(user: lecturerOf('o1'), offerings: repo);
      await a.pump(tester, '/staff/offerings');
      expect(
        find.text('You do not have permission to do this.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow', (tester) async {
        final a = StudentApp(
          user: lecturerOf('o1'),
          offerings: FakeOfferingRepository(
            staff: [
              offering(
                'o1',
                title: 'A very long course title ' * 6,
                roles: const ['Lecturer', 'TA'],
              ),
            ],
          ),
        );
        await a.pump(tester, '/staff/offerings', width: width);
        expect(tester.takeException(), isNull);
        expect(find.text('Lecturer'), findsOneWidget);
      });
    }
  });

  group('materials (staff)', () {
    for (final role in [('TA', false), ('Lecturer', true)]) {
      testWidgets('a ${role.$1} sees Upload, Delete and "Hidden until"', (
        tester,
      ) async {
        final a = app(
          user: role.$2 ? lecturerOf('o1') : taOf('o1'),
          roles: [role.$1],
          materials: FakeMaterialRepository([material('m1'), hiddenMaterial()]),
        );
        await a.pump(tester, '/offerings/o1/weeks/general');
        expect(find.text('Upload material'), findsOneWidget);
        expect(find.text('Delete'), findsNWidgets(2));
        expect(find.text('Secret exam notes'), findsOneWidget);
        expect(
          find.text(
            'Hidden until ${formatDateTime(DateTime.utc(2026, 12, 20, 9))}',
          ),
          findsOneWidget,
        );
        // The visible material has no such chip.
        expect(find.textContaining('Hidden until'), findsOneWidget);
      });
    }

    testWidgets('a past visibleFrom shows no chip', (tester) async {
      final past = CourseMaterial(
        id: 'm3',
        offeringId: 'o1',
        title: 'Old',
        contentType: 'application/pdf',
        sizeBytes: 1,
        sha256: 'aa',
        visibleFrom: DateTime.utc(2026, 1, 1),
        createdAt: DateTime.utc(2026, 1, 1),
      );
      final a = app(
        user: lecturerOf('o1'),
        materials: FakeMaterialRepository([past]),
      );
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.textContaining('Hidden until'), findsNothing);
    });

    testWidgets('a student sees no upload, delete or hidden chip', (
      tester,
    ) async {
      final a = StudentApp(
        user: studentUser(),
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        materials: FakeMaterialRepository([material('m1')]),
      );
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('Lecture 1'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      expect(find.text('Upload material'), findsNothing);
      expect(find.text('Delete'), findsNothing);
      expect(find.textContaining('Hidden until'), findsNothing);
      expect(find.byIcon(Icons.upload_file), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    });

    testWidgets('a Course Director gets no upload or delete', (tester) async {
      final a = StudentApp(
        user: directorUser(),
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        materials: FakeMaterialRepository([material('m1')]),
      );
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('Upload material'), findsNothing);
      expect(find.text('Delete'), findsNothing);
    });

    group('upload dialog', () {
      Future<StudentApp> open(
        WidgetTester tester, {
        FakeMaterialRepository? materials,
      }) async {
        final a = app(
          user: lecturerOf('o1'),
          materials: materials ?? FakeMaterialRepository([]),
        );
        await a.pump(tester, '/offerings/o1/weeks/general');
        await tapVisible(tester, find.text('Upload material'));
        return a;
      }

      testWidgets('uploads title, date and file, then the list reloads', (
        tester,
      ) async {
        final repo = FakeMaterialRepository([]);
        await open(tester, materials: repo);
        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.enterText(field('Title (optional)'), '  Week 1  ');
        await pickDateTime(tester, find.byType(DateTimeField));
        pickFile(tester, 'week1.pdf');
        await tester.pump();
        await tester.tap(dialogButton('Upload'));
        await tester.pumpAndSettle();
        final call = repo.uploads.single;
        expect(call.title, 'Week 1');
        expect(call.visibleFrom, isNotNull);
        expect(call.visibleFrom!.isUtc, isTrue);
        expect(call.filename, 'week1.pdf');
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Material uploaded.'), findsOneWidget);
        expect(find.text('Week 1'), findsOneWidget);
      });

      testWidgets('without a file it says "Choose a file."', (tester) async {
        final repo = FakeMaterialRepository([]);
        await open(tester, materials: repo);
        await tester.tap(dialogButton('Upload'));
        await tester.pumpAndSettle();
        expect(find.text('Choose a file.'), findsOneWidget);
        expect(repo.uploads, isEmpty);
        expect(find.byType(AlertDialog), findsOneWidget);
      });

      testWidgets('the title field is limited to 200 characters', (
        tester,
      ) async {
        await open(tester);
        final title = tester.widget<TextField>(
          find.descendant(
            of: field('Title (optional)'),
            matching: find.byType(TextField),
          ),
        );
        expect(title.maxLength, 200);
      });

      testWidgets('Upload is disabled while uploading, with a progress bar', (
        tester,
      ) async {
        final repo = FakeMaterialRepository([]);
        final gate = Completer<void>();
        repo.onUpload = (call, progress) async {
          progress?.call(5, 10);
          await gate.future;
          return Ok(material('m9', title: 'Done'));
        };
        await open(tester, materials: repo);
        pickFile(tester, 'week1.pdf');
        await tester.pump();
        await tester.tap(dialogButton('Upload'));
        await tester.pump();
        await tester.pump();
        final busy = tester.widget<FilledButton>(dialogButton('Uploading…'));
        expect(busy.onPressed, isNull);
        final bar = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );
        expect(bar.value, 0.5);
        expect(repo.uploads, hasLength(1));
        gate.complete();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(repo.uploads, hasLength(1));
      });

      testWidgets('an upload code shows under the file field', (tester) async {
        final repo = FakeMaterialRepository([])
          ..onUpload = (_, _) async => const Err(
            ValidationFailure({
              'file': ['raw server text'],
            }, code: 'upload.signature_mismatch'),
          );
        await open(tester, materials: repo);
        pickFile(tester, 'week1.pdf');
        await tester.pump();
        await tester.tap(dialogButton('Upload'));
        await tester.pumpAndSettle();
        expect(
          find.text('The file content does not match its type.'),
          findsOneWidget,
        );
        expect(find.text('raw server text'), findsNothing);
        expect(find.byType(AlertDialog), findsOneWidget);
      });

      testWidgets('413 and 429 show their messages', (tester) async {
        final repo = FakeMaterialRepository([])
          ..onUpload = (_, _) async => const Err(
            ValidationFailure({
              'file': ['x'],
            }, code: 'upload.too_large'),
          );
        await open(tester, materials: repo);
        pickFile(tester, 'week1.pdf');
        await tester.pump();
        await tester.tap(dialogButton('Upload'));
        await tester.pumpAndSettle();
        expect(
          find.text('The file is too large (maximum 25 MB).'),
          findsOneWidget,
        );
        repo.onUpload = (_, _) async => const Err(RateLimitedFailure());
        await tester.tap(dialogButton('Upload'));
        await tester.pumpAndSettle();
        expect(
          find.text('Too many attempts. Please wait a minute and try again.'),
          findsOneWidget,
        );
      });

      testWidgets('Cancel closes the dialog without a request', (tester) async {
        final repo = FakeMaterialRepository([]);
        await open(tester, materials: repo);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(repo.uploads, isEmpty);
      });
    });

    group('delete', () {
      testWidgets('asks first; Cancel deletes nothing', (tester) async {
        final repo = FakeMaterialRepository([material('m1')]);
        final a = app(user: lecturerOf('o1'), materials: repo);
        await a.pump(tester, '/offerings/o1/weeks/general');
        await tapVisible(tester, find.text('Delete'));
        expect(find.text('Delete this material?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(repo.deleted, isEmpty);
        expect(find.text('Lecture 1'), findsOneWidget);
      });

      testWidgets('Confirm deletes and the row disappears', (tester) async {
        final repo = FakeMaterialRepository([material('m1')]);
        final a = app(user: taOf('o1'), roles: const ['TA'], materials: repo);
        await a.pump(tester, '/offerings/o1/weeks/general');
        await tapVisible(tester, find.text('Delete'));
        await tester.tap(dialogButton('Delete'));
        await tester.pumpAndSettle();
        expect(repo.deleted, ['m1']);
        expect(find.text('Lecture 1'), findsNothing);
        expect(find.text('Material deleted.'), findsOneWidget);
      });

      testWidgets('a 404 shows the not-found message', (tester) async {
        final repo = FakeMaterialRepository([material('m1')])
          ..deleteResult = const Err(NotFoundFailure());
        final a = app(user: lecturerOf('o1'), materials: repo);
        await a.pump(tester, '/offerings/o1/weeks/general');
        await tapVisible(tester, find.text('Delete'));
        await tester.tap(dialogButton('Delete'));
        await tester.pumpAndSettle();
        expect(find.text(notFound), findsOneWidget);
        expect(find.text('Material deleted.'), findsNothing);
      });
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('staff materials render at $width with no overflow', (
        tester,
      ) async {
        final a = app(
          user: lecturerOf('o1'),
          materials: FakeMaterialRepository([
            material('m1', title: 'x' * 90),
            hiddenMaterial(),
          ]),
        );
        await a.pump(tester, '/offerings/o1/weeks/general', width: width);
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.text('Upload material'));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('assignments (staff)', () {
    final due = DateTime.utc(2026, 12, 1, 12);

    FakeAssignmentRepository repo() => FakeAssignmentRepository([
      assignment('a1', title: 'Essay', dueAt: due, instructions: 'Old text'),
    ]);

    testWidgets('staff can create an assignment', (tester) async {
      final r = repo();
      final a = app(user: lecturerOf('o1'), assignments: r);
      await a.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.text('New assignment'));
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.enterText(field('Title'), '  Project  ');
      await tester.enterText(field('Instructions (optional)'), 'Do it.');
      await pickDateTime(tester, find.byType(DateTimeField));
      await tester.enterText(field('Maximum mark'), '75.5');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(r.created, hasLength(1));
      final input = r.created.single;
      expect(input.title, 'Project');
      expect(input.instructions, 'Do it.');
      expect(input.maxMark, 75.5);
      expect(input.dueAt.isUtc, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Assignment created.'), findsOneWidget);
      // The list reloaded.
      expect(find.text('Project'), findsOneWidget);
    });

    testWidgets('the form checks title, due date and maximum mark first', (
      tester,
    ) async {
      final r = repo();
      final a = app(user: lecturerOf('o1'), assignments: r);
      await a.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.text('New assignment'));
      await tester.enterText(field('Maximum mark'), '1000');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Title is required'), findsOneWidget);
      expect(find.text('Choose a due date and time'), findsOneWidget);
      expect(find.text('Must be above 0 and at most 999.99'), findsOneWidget);
      expect(r.created, isEmpty);
      await tester.enterText(field('Maximum mark'), '0');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Must be above 0 and at most 999.99'), findsOneWidget);
      await tester.enterText(field('Maximum mark'), '1.234');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('At most 2 decimal places'), findsOneWidget);
    });

    testWidgets('the fields have the backend limits and keyboards', (
      tester,
    ) async {
      final a = app(user: lecturerOf('o1'), assignments: repo());
      await a.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.text('New assignment'));
      TextField inner(String label) => tester.widget<TextField>(
        find.descendant(of: field(label), matching: find.byType(TextField)),
      );
      expect(inner('Title').maxLength, 200);
      expect(inner('Instructions (optional)').maxLength, 8000);
      expect(inner('Instructions (optional)').maxLines, greaterThan(1));
      expect(
        inner('Maximum mark').keyboardType,
        const TextInputType.numberWithOptions(decimal: true),
      );
    });

    testWidgets('a server 400 shows the field error under the field', (
      tester,
    ) async {
      final r = repo()
        ..saveFailure = const ValidationFailure({
          'title': ['That title is not allowed.'],
        });
      final a = app(user: lecturerOf('o1'), assignments: r);
      await a.pump(tester, '/offerings/o1/weeks/general');
      await tapVisible(tester, find.text('New assignment'));
      await tester.enterText(field('Title'), 'x');
      await pickDateTime(tester, find.byType(DateTimeField));
      await tester.enterText(field('Maximum mark'), '10');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(find.text('That title is not allowed.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('Edit on the detail page is a PUT with the new fields', (
      tester,
    ) async {
      final r = repo();
      final a = app(user: taOf('o1'), roles: const ['TA'], assignments: r);
      await a.pump(tester, '/offerings/o1/assignments/a1');
      await tapVisible(tester, find.text('Edit'));
      // Pre-filled from the assignment.
      expect(
        tester.widget<TextFormField>(field('Title')).controller?.text,
        'Essay',
      );
      expect(
        tester
            .widget<TextFormField>(field('Instructions (optional)'))
            .controller
            ?.text,
        'Old text',
      );
      expect(
        tester.widget<TextFormField>(field('Maximum mark')).controller?.text,
        '100',
      );
      expect(find.text(formatDateTime(due)), findsWidgets);
      await tester.enterText(field('Title'), 'Essay (final)');
      await tester.enterText(field('Instructions (optional)'), '');
      await tester.tap(dialogButton('Save'));
      await tester.pumpAndSettle();
      expect(r.created, isEmpty);
      final (id, input) = r.updated.single;
      expect(id, 'a1');
      expect(input.title, 'Essay (final)');
      expect(input.instructions, isNull);
      expect(input.maxMark, 100);
      expect(input.dueAt, due);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Assignment saved.'), findsOneWidget);
      // The detail reloaded.
      expect(find.text('Essay (final)'), findsOneWidget);
      expect(find.text('No instructions.'), findsOneWidget);
    });

    testWidgets('View submissions opens the submissions page', (tester) async {
      final a = app(user: lecturerOf('o1'), assignments: repo());
      await a.pump(tester, '/offerings/o1/assignments/a1');
      await tapVisible(tester, find.text('View submissions'));
      expect(a.location, '/offerings/o1/assignments/a1/submissions');
      expect(find.text('Submissions: Essay'), findsOneWidget);
    });

    testWidgets('a student sees no create, edit or submissions button', (
      tester,
    ) async {
      final a = StudentApp(
        user: studentUser(),
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        assignments: repo(),
      );
      await a.pump(tester, '/offerings/o1/weeks/general');
      expect(find.text('Essay'), findsOneWidget);
      expect(find.text('New assignment'), findsNothing);
      await tapVisible(tester, find.text('Open'));
      expect(a.location, '/offerings/o1/assignments/a1');
      expect(find.text('Edit'), findsNothing);
      expect(find.text('View submissions'), findsNothing);
      expect(find.byIcon(Icons.edit), findsNothing);
    });

    testWidgets('a Course Director gets no create or edit button', (
      tester,
    ) async {
      final a = StudentApp(
        user: directorUser(),
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        assignments: repo(),
      );
      await a.pump(tester, '/offerings/o1/assignments/a1');
      expect(find.text('Edit'), findsNothing);
      expect(find.text('View submissions'), findsNothing);
    });
  });

  group('announcements (staff)', () {
    testWidgets('staff can post an announcement', (tester) async {
      final r = FakeOfferingAnnouncementRepository([announcement(1)]);
      final a = app(user: lecturerOf('o1'), announcements: r);
      await a.pump(tester, '/offerings/o1/announcements');
      await tapVisible(tester, find.text('New announcement'));
      await tester.enterText(field('Title'), ' Exam date ');
      await tester.enterText(field('Message'), 'Line one\nLine two');
      await tester.tap(dialogButton('Post'));
      await tester.pumpAndSettle();
      expect(r.created.single, ('Exam date', 'Line one\nLine two'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Announcement posted.'), findsOneWidget);
      expect(find.text('Exam date'), findsOneWidget);
    });

    testWidgets('title and message are required and limited', (tester) async {
      final r = FakeOfferingAnnouncementRepository([]);
      final a = app(user: taOf('o1'), roles: const ['TA'], announcements: r);
      await a.pump(tester, '/offerings/o1/announcements');
      await tapVisible(tester, find.text('New announcement'));
      TextField inner(String label) => tester.widget<TextField>(
        find.descendant(of: field(label), matching: find.byType(TextField)),
      );
      expect(inner('Title').maxLength, 200);
      expect(inner('Message').maxLength, 10000);
      expect(inner('Message').maxLines, greaterThan(1));
      await tester.tap(dialogButton('Post'));
      await tester.pumpAndSettle();
      expect(find.text('Title is required'), findsOneWidget);
      expect(find.text('Message is required'), findsOneWidget);
      expect(r.created, isEmpty);
    });

    testWidgets('delete asks first, then removes the card', (tester) async {
      final r = FakeOfferingAnnouncementRepository([
        announcement(1),
        announcement(2),
      ]);
      final a = app(user: lecturerOf('o1'), announcements: r);
      await a.pump(tester, '/offerings/o1/announcements');
      await tapVisible(tester, find.text('Delete').first);
      expect(find.text('Delete this announcement?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(r.deleted, isEmpty);
      await tapVisible(tester, find.text('Delete').first);
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      expect(r.deleted, hasLength(1));
      expect(find.text('Announcement deleted.'), findsOneWidget);
      expect(find.byType(Card), findsNWidgets(1));
    });

    testWidgets('a failed delete shows a fixed message', (tester) async {
      final r = FakeOfferingAnnouncementRepository([announcement(1)])
        ..deleteResult = const Err(NotFoundFailure());
      final a = app(user: lecturerOf('o1'), announcements: r);
      await a.pump(tester, '/offerings/o1/announcements');
      await tapVisible(tester, find.text('Delete'));
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      expect(find.text(notFound), findsOneWidget);
    });

    testWidgets('a student sees no create or delete', (tester) async {
      final a = StudentApp(
        user: studentUser(),
        offerings: FakeOfferingRepository(student: [offering('o1')]),
        offeringAnnouncements: FakeOfferingAnnouncementRepository([
          announcement(1),
        ]),
      );
      await a.pump(tester, '/offerings/o1/announcements');
      expect(find.text('Notice 1'), findsOneWidget);
      expect(find.text('New announcement'), findsNothing);
      expect(find.text('Delete'), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    });
  });
}
