import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/features/announcements/announcements_providers.dart';
import 'package:frontend/features/announcements/presentation/viewmodels/announcement_form_view_model.dart';
import 'package:frontend/features/announcements/presentation/viewmodels/delete_announcement_view_model.dart';
import 'package:frontend/features/announcements/presentation/viewmodels/offering_announcements_view_model.dart';
import 'package:frontend/features/assignments/assignments_providers.dart';
import 'package:frontend/features/assignments/presentation/viewmodels/assignment_form_view_model.dart';
import 'package:frontend/features/assignments/presentation/viewmodels/assignments_view_model.dart';
import 'package:frontend/features/courses/courses_providers.dart';
import 'package:frontend/features/courses/presentation/viewmodels/delete_material_view_model.dart';
import 'package:frontend/features/courses/presentation/viewmodels/materials_view_model.dart';
import 'package:frontend/features/courses/presentation/viewmodels/upload_material_view_model.dart';
import 'package:frontend/features/grades/domain/entities/submission_grade.dart';
import 'package:frontend/features/grades/grades_providers.dart';
import 'package:frontend/features/grades/presentation/viewmodels/grade_editor_view_model.dart';
import 'package:frontend/features/grades/presentation/viewmodels/grade_publish_view_model.dart';
import 'package:frontend/features/submissions/domain/entities/draft_count.dart';
import 'package:frontend/features/submissions/domain/entities/upload_file.dart';
import 'package:frontend/features/submissions/presentation/viewmodels/assignment_submissions_view_model.dart';
import 'package:frontend/features/submissions/submissions_providers.dart';

import '../../support/harness.dart';
import '../student_support.dart';

UploadFile _file({String name = 'notes.pdf', String content = '%PDF-1.4 x'}) =>
    UploadFile(
      name: name,
      size: content.length,
      readBytes: () async => Uint8List.fromList(content.codeUnits),
    );

ProviderContainer _container(List<Override> overrides) {
  final c = ProviderContainer(
    retry: (count, error) => null,
    overrides: overrides,
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('GradeEditorViewModel', () {
    late FakeSubmissionRepository submissions;
    late FakeGradeRepository grades;
    late ProviderContainer container;
    final provider = gradeEditorViewModelProvider('o1', 'a1', 's1');

    setUp(() {
      submissions = FakeSubmissionRepository()
        ..staffItems = [staffSubmission('s1'), staffSubmission('s2')];
      grades = FakeGradeRepository(const [], linked: submissions);
      container = _container([
        gradeRepositoryProvider.overrideWithValue(grades),
        submissionRepositoryProvider.overrideWithValue(submissions),
      ]);
    });

    Future<void> openTable() async {
      container.listen(
        assignmentSubmissionsViewModelProvider('o1', 'a1'),
        (_, _) {},
      );
      await container.read(
        assignmentSubmissionsViewModelProvider('o1', 'a1').future,
      );
    }

    test(
      'saving sends {mark, feedback} trimmed, then the state is saved',
      () async {
        container.listen(provider, (_, _) {});
        await openTable();
        final vm = container.read(provider.notifier);
        expect(container.read(provider), const GradeEditorState());
        await vm.save(
          markText: ' 87.5 ',
          feedbackText: '  Well done  ',
          maxMark: 100,
        );
        final state = container.read(provider);
        expect(state.saving, isFalse);
        expect(state.saved?.mark, 87.5);
        expect(state.saved?.isDraft, isTrue);
        expect(state.markError, isNull);
        expect(state.errorMessage, isNull);
        expect(grades.saved.single.submissionId, 's1');
        expect(grades.saved.single.input.mark, 87.5);
        expect(grades.saved.single.input.feedback, 'Well done');
      },
    );

    test('an empty feedback is sent as null', () async {
      container.listen(provider, (_, _) {});
      await container
          .read(provider.notifier)
          .save(markText: '10', feedbackText: '   ', maxMark: 100);
      expect(grades.saved.single.input.feedback, isNull);
    });

    test('the state is saving while the request runs', () async {
      container.listen(provider, (_, _) {});
      final gate = Completer<void>();
      grades.gate = gate.future;
      final running = container
          .read(provider.notifier)
          .save(markText: '5', feedbackText: '', maxMark: 10);
      await settle();
      expect(container.read(provider).saving, isTrue);
      gate.complete();
      await running;
      expect(container.read(provider).saving, isFalse);
      expect(container.read(provider).saved, isNotNull);
    });

    test('a second save while saving is ignored', () async {
      container.listen(provider, (_, _) {});
      final gate = Completer<void>();
      grades.gate = gate.future;
      final vm = container.read(provider.notifier);
      final a = vm.save(markText: '5', feedbackText: '', maxMark: 10);
      await settle();
      final b = vm.save(markText: '6', feedbackText: '', maxMark: 10);
      gate.complete();
      await Future.wait([a, b]);
      expect(grades.saved, hasLength(1));
    });

    test('a bad mark is refused before any request', () async {
      container.listen(provider, (_, _) {});
      final vm = container.read(provider.notifier);
      await vm.save(markText: '101', feedbackText: '', maxMark: 100);
      expect(container.read(provider).markError, 'Must be between 0 and 100');
      await vm.save(markText: '1.234', feedbackText: '', maxMark: 100);
      expect(container.read(provider).markError, 'At most 2 decimal places');
      await vm.save(markText: '', feedbackText: '', maxMark: 100);
      expect(container.read(provider).markError, 'Enter a number');
      await vm.save(markText: '5', feedbackText: 'x' * 4001, maxMark: 100);
      expect(container.read(provider).feedbackError, 'Max 4000 characters');
      expect(grades.saved, isEmpty);
    });

    test('400 field errors go under the fields', () async {
      container.listen(provider, (_, _) {});
      grades.saveFailure = const ValidationFailure({
        'mark': ['The mark is not valid.'],
        'feedback': ['Too long.'],
      });
      await container
          .read(provider.notifier)
          .save(markText: '5', feedbackText: 'x', maxMark: 10);
      final state = container.read(provider);
      expect(state.markError, 'The mark is not valid.');
      expect(state.feedbackError, 'Too long.');
      expect(state.errorMessage, isNull);
      expect(state.saved, isNull);
    });

    test('the domain 400 codes become a mark message', () async {
      container.listen(provider, (_, _) {});
      grades.saveFailure = const ValidationFailure(
        {},
        code: 'grade.mark_out_of_range',
      );
      await container
          .read(provider.notifier)
          .save(markText: '5', feedbackText: '', maxMark: 10);
      expect(container.read(provider).markError, 'Must be between 0 and 10');
      grades.saveFailure = const ValidationFailure(
        {},
        code: 'grade.mark_precision',
      );
      await container
          .read(provider.notifier)
          .save(markText: '5', feedbackText: '', maxMark: 10);
      expect(container.read(provider).markError, 'At most 2 decimal places');
    });

    test('409 grade.published_locked locks the editor and reloads', () async {
      container.listen(provider, (_, _) {});
      await openTable();
      submissions.staffCalls.clear();
      grades.saveFailure = const ConflictFailure(
        code: 'grade.published_locked',
      );
      await container
          .read(provider.notifier)
          .save(markText: '5', feedbackText: '', maxMark: 10);
      final state = container.read(provider);
      expect(state.locked, isTrue);
      expect(
        state.errorMessage,
        'This grade is already published and can no longer be changed here.',
      );
      expect(state.saved, isNull);
      await settle();
      // The table was loaded again.
      expect(submissions.staffCalls, ['1 20']);
    });

    test('other failures give a fixed message', () async {
      container.listen(provider, (_, _) {});
      grades.saveFailure = const ForbiddenFailure();
      await container
          .read(provider.notifier)
          .save(markText: '5', feedbackText: '', maxMark: 10);
      expect(
        container.read(provider).errorMessage,
        'You do not have permission to do this.',
      );
      grades.saveFailure = const ServerFailure(null);
      await container
          .read(provider.notifier)
          .save(markText: '5', feedbackText: '', maxMark: 10);
      expect(container.read(provider).errorMessage, 'Something went wrong.');
    });

    test('a saved grade shows in the table after the reload', () async {
      container.listen(provider, (_, _) {});
      await openTable();
      await container
          .read(provider.notifier)
          .save(markText: '42', feedbackText: '', maxMark: 100);
      await settle();
      final page = container
          .read(assignmentSubmissionsViewModelProvider('o1', 'a1'))
          .requireValue;
      expect(page.items.first.grade?.mark, 42);
    });
  });

  group('GradePublishViewModel', () {
    late FakeSubmissionRepository submissions;
    late FakeGradeRepository grades;
    late ProviderContainer container;
    final provider = gradePublishViewModelProvider('o1', 'a1');

    setUp(() {
      submissions = FakeSubmissionRepository()
        ..staffItems = [
          staffSubmission('s1', grade: submissionGrade('s1')),
          staffSubmission('s2', grade: submissionGrade('s2')),
          staffSubmission(
            's3',
            grade: submissionGrade('s3', status: GradeStatus.published),
          ),
          staffSubmission('s4'),
        ];
      grades = FakeGradeRepository(const [], linked: submissions);
      container = _container([
        gradeRepositoryProvider.overrideWithValue(grades),
        submissionRepositoryProvider.overrideWithValue(submissions),
      ]);
      container.listen(provider, (_, _) {});
    });

    test('a second publish while one runs is ignored', () async {
      final gate = Completer<void>();
      grades.gate = gate.future;
      final vm = container.read(provider.notifier);
      final a = vm.publishAll();
      await settle();
      expect(container.read(provider).busy, isTrue);
      final b = vm.publishAll();
      gate.complete();
      await Future.wait([a, b]);
      expect(grades.publishAllCalls, 1);
    });

    test('publish all reloads the table and the offering announcements '
        '(the server posts a course-wide one)', () async {
      container.listen(
        assignmentSubmissionsViewModelProvider('o1', 'a1'),
        (_, _) {},
      );
      await container.read(
        assignmentSubmissionsViewModelProvider('o1', 'a1').future,
      );
      final announcements = FakeOfferingAnnouncementRepository([]);
      final other = _container([
        gradeRepositoryProvider.overrideWithValue(grades),
        submissionRepositoryProvider.overrideWithValue(submissions),
        offeringAnnouncementRepositoryProvider.overrideWithValue(announcements),
      ]);
      other.listen(offeringAnnouncementsViewModelProvider('o1'), (_, _) {});
      other.listen(
        assignmentSubmissionsViewModelProvider('o1', 'a1'),
        (_, _) {},
      );
      other.listen(provider, (_, _) {});
      await other.read(offeringAnnouncementsViewModelProvider('o1').future);
      announcements.items = [announcement(7)];
      await other.read(provider.notifier).publishAll();
      await settle();
      final page = await other.read(
        offeringAnnouncementsViewModelProvider('o1').future,
      );
      expect(page.items.map((a) => a.id), ['an7']);
    });

    test('409 grade.ungraded_submissions shows a clear message', () async {
      grades.publishAllFailure = const ConflictFailure(
        code: 'grade.ungraded_submissions',
      );
      await container.read(provider.notifier).publishAll();
      final state = container.read(provider);
      expect(
        state.message,
        'Some submissions have no grade yet. Grade every submission, then '
        'publish all.',
      );
      expect(state.isError, isTrue);
      expect(state.busy, isFalse);
    });

    test('publish all: the message uses the count from the response', () async {
      await container.read(provider.notifier).publishAll();
      final state = container.read(provider);
      expect(state.message, 'Published 2 grades.');
      expect(state.publishedCount, 2);
      expect(state.isError, isFalse);
      expect(grades.publishAllCalls, 1);
    });

    test('publish all with nothing left says 0 grades', () async {
      await container.read(provider.notifier).publishAll();
      await container.read(provider.notifier).publishAll();
      final state = container.read(provider);
      expect(state.message, 'Published 0 grades.');
      expect(state.publishedCount, 0);
      expect(state.messageId, 2);
    });

    test('one grade is "1 grade"', () async {
      submissions.staffItems = [
        staffSubmission('s1', grade: submissionGrade('s1')),
      ];
      await container.read(provider.notifier).publishAll();
      expect(container.read(provider).message, 'Published 1 grade.');
    });

    test('publish all: 404 shows the not-found message', () async {
      grades.publishAllFailure = const NotFoundFailure();
      await container.read(provider.notifier).publishAll();
      expect(container.read(provider).isError, isTrue);
      expect(container.read(provider).publishedCount, isNull);
    });
  });

  group('DraftCountViewModel', () {
    test('counts the drafts and recounts on demand', () async {
      final submissions = FakeSubmissionRepository()
        ..staffItems = [
          staffSubmission('s1', grade: submissionGrade('s1')),
          staffSubmission('s2'),
        ];
      final c = _container([
        submissionRepositoryProvider.overrideWithValue(submissions),
      ]);
      final provider = draftCountViewModelProvider('o1', 'a1');
      c.listen(provider, (_, _) {});
      expect(
        await c.read(provider.future),
        const DraftCount(count: 1, ungraded: 1),
      );

      submissions.staffItems = [
        staffSubmission('s1', grade: submissionGrade('s1')),
        staffSubmission('s2', grade: submissionGrade('s2')),
      ];
      final fresh = await c.read(provider.notifier).recount();
      expect(fresh, const DraftCount(count: 2));
      expect(fresh?.canPublishAll, isTrue);
      expect(c.read(provider).value, const DraftCount(count: 2));
    });

    test('an ungraded latest submission blocks publish all', () async {
      final submissions = FakeSubmissionRepository()
        ..staffItems = [
          staffSubmission('s1', grade: submissionGrade('s1')),
          staffSubmission('s2'),
        ];
      final c = _container([
        submissionRepositoryProvider.overrideWithValue(submissions),
      ]);
      final provider = draftCountViewModelProvider('o1', 'a1');
      c.listen(provider, (_, _) {});
      final count = await c.read(provider.future);
      expect(count.hasUngraded, isTrue);
      expect(count.canPublishAll, isFalse);
    });

    test('no drafts at all is not publishable either', () async {
      expect(const DraftCount(count: 0).canPublishAll, isFalse);
      expect(const DraftCount(count: 2).canPublishAll, isTrue);
      expect(const DraftCount(count: 2, ungraded: 1).canPublishAll, isFalse);
    });

    test('only the latest attempt of a student counts as ungraded', () async {
      final submissions = FakeSubmissionRepository()
        ..staffItems = [
          // Student with two attempts: an old one without a grade, a newer
          // one with a draft. Nothing is ungraded.
          staffSubmission('s1', attempt: 1, studentId: 'u1'),
          staffSubmission(
            's2',
            attempt: 2,
            studentId: 'u1',
            grade: submissionGrade('s2'),
          ),
          // Another student whose latest attempt has no grade.
          staffSubmission(
            's3',
            attempt: 1,
            studentId: 'u2',
            grade: submissionGrade('s3'),
          ),
          staffSubmission('s4', attempt: 2, studentId: 'u2'),
        ];
      final c = _container([
        submissionRepositoryProvider.overrideWithValue(submissions),
      ]);
      final provider = draftCountViewModelProvider('o1', 'a1');
      c.listen(provider, (_, _) {});
      final count = await c.read(provider.future);
      expect(count.count, 2);
      expect(count.ungraded, 1);
    });

    test('a failed recount returns null and keeps the error', () async {
      final submissions = FakeSubmissionRepository();
      final c = _container([
        submissionRepositoryProvider.overrideWithValue(submissions),
      ]);
      final provider = draftCountViewModelProvider('o1', 'a1');
      c.listen(provider, (_, _) {});
      await c.read(provider.future);
      submissions.staffFailure = const ForbiddenFailure();
      expect(await c.read(provider.notifier).recount(), isNull);
      expect(c.read(provider).hasError, isTrue);
    });
  });

  group('UploadMaterialViewModel', () {
    late FakeMaterialRepository materials;
    late ProviderContainer container;
    final provider = uploadMaterialViewModelProvider('o1');

    setUp(() {
      materials = FakeMaterialRepository([]);
      container = _container([
        materialRepositoryProvider.overrideWithValue(materials),
      ]);
      container.listen(provider, (_, _) {});
    });

    test(
      'uploading with progress, then uploaded and the list reloads',
      () async {
        container.listen(materialsViewModelProvider('o1'), (_, _) {});
        await container.read(materialsViewModelProvider('o1').future);
        materials.offeringIds.clear();
        final gate = Completer<void>();
        materials.onUpload = (call, progress) async {
          progress?.call(5, 10);
          await gate.future;
          return Ok(material('m9', title: call.title ?? call.filename));
        };
        final running = container
            .read(provider.notifier)
            .upload(
              title: ' Week 1 ',
              visibleFrom: DateTime.utc(2026, 12, 1),
              file: _file(),
            );
        await settle();
        var state = container.read(provider);
        expect(state.uploading, isTrue);
        expect(state.progress, 0.5);
        expect(state.uploaded, isFalse);
        gate.complete();
        await running;
        state = container.read(provider);
        expect(state.uploading, isFalse);
        expect(state.uploaded, isTrue);
        expect(state.progress, 1);
        expect(materials.uploads.single.title, 'Week 1');
        expect(materials.uploads.single.visibleFrom, DateTime.utc(2026, 12, 1));
        expect(materials.uploads.single.filename, 'notes.pdf');
        await settle();
        expect(materials.offeringIds, ['o1']);
      },
    );

    test('an empty title is sent as null', () async {
      await container
          .read(provider.notifier)
          .upload(title: '   ', visibleFrom: null, file: _file());
      expect(materials.uploads.single.title, isNull);
      expect(materials.uploads.single.visibleFrom, isNull);
    });

    test('a second upload while uploading is ignored', () async {
      final gate = Completer<void>();
      materials.onUpload = (call, progress) async {
        await gate.future;
        return Ok(material('m9'));
      };
      final vm = container.read(provider.notifier);
      final a = vm.upload(title: null, visibleFrom: null, file: _file());
      await settle();
      final b = vm.upload(title: null, visibleFrom: null, file: _file());
      gate.complete();
      await Future.wait([a, b]);
      expect(materials.uploads, hasLength(1));
    });

    test('no file, a bad file and a long title are refused locally', () async {
      final vm = container.read(provider.notifier);
      await vm.upload(title: null, visibleFrom: null, file: null);
      expect(container.read(provider).fileError, 'Choose a file.');
      await vm.upload(
        title: null,
        visibleFrom: null,
        file: _file(name: 'run.exe'),
      );
      expect(container.read(provider).fileError, contains('not allowed'));
      await vm.upload(title: 'x' * 201, visibleFrom: null, file: _file());
      expect(container.read(provider).titleError, 'Max 200 characters');
      expect(materials.uploads, isEmpty);
    });

    test('upload codes go under the file field, as fixed messages', () async {
      final vm = container.read(provider.notifier);
      for (final (code, message) in [
        ('upload.extension_not_allowed', 'This file type is not allowed.'),
        (
          'upload.signature_mismatch',
          'The file content does not match its type.',
        ),
        ('upload.single_file_only', 'Send one file only.'),
        ('upload.empty', 'The file is empty.'),
      ]) {
        materials.onUpload = (_, _) async => Err(
          ValidationFailure({
            'file': ['server text that must not be shown'],
          }, code: code),
        );
        await vm.upload(title: null, visibleFrom: null, file: _file());
        final state = container.read(provider);
        expect(state.fileError, message);
        expect(state.errorMessage, isNull);
        expect(state.uploading, isFalse);
      }
    });

    test('413 is the too-large message under the file field', () async {
      materials.onUpload = (_, _) async => const Err(
        ValidationFailure({
          'file': ['x'],
        }, code: 'upload.too_large'),
      );
      await container
          .read(provider.notifier)
          .upload(title: null, visibleFrom: null, file: _file());
      expect(
        container.read(provider).fileError,
        'The file is too large (maximum 25 MB).',
      );
    });

    test(
      'field errors on title and visibleFrom go under those fields',
      () async {
        materials.onUpload = (_, _) async => const Err(
          ValidationFailure({
            'title': ['Title is too long.'],
            'visibleFrom': ['Bad date.'],
          }),
        );
        await container
            .read(provider.notifier)
            .upload(title: 'a', visibleFrom: null, file: _file());
        final state = container.read(provider);
        expect(state.titleError, 'Title is too long.');
        expect(state.visibleFromError, 'Bad date.');
        expect(state.errorMessage, isNull);
      },
    );

    test('429, 403, 404 and a network error give a general message', () async {
      final vm = container.read(provider.notifier);
      for (final (failure, message) in <(Failure, String)>[
        (
          const RateLimitedFailure(),
          'Too many attempts. Please wait a minute and try again.',
        ),
        (const ForbiddenFailure(), 'You do not have permission to do this.'),
        (
          const NotFoundFailure(),
          'This item was not found or you do not have access to it.',
        ),
        (
          const NetworkFailure(),
          'Cannot reach the server. Check your connection and try again.',
        ),
      ]) {
        materials.onUpload = (_, _) async => Err(failure);
        await vm.upload(title: null, visibleFrom: null, file: _file());
        final state = container.read(provider);
        expect(state.errorMessage, message);
        expect(state.fileError, isNull);
        expect(state.uploaded, isFalse);
      }
    });

    test('an unreadable file gives a read error and no request', () async {
      await container
          .read(provider.notifier)
          .upload(
            title: null,
            visibleFrom: null,
            file: UploadFile(
              name: 'a.pdf',
              size: 3,
              readBytes: () async => throw Exception('boom'),
            ),
          );
      expect(container.read(provider).fileError, contains('could not be read'));
      expect(materials.uploads, isEmpty);
    });
  });

  group('DeleteMaterialViewModel', () {
    test('delete reloads the list; an error gives a fixed message', () async {
      final materials = FakeMaterialRepository([
        material('m1'),
        material('m2'),
      ]);
      final c = _container([
        materialRepositoryProvider.overrideWithValue(materials),
      ]);
      final provider = deleteMaterialViewModelProvider('o1');
      c.listen(provider, (_, _) {});
      c.listen(materialsViewModelProvider('o1'), (_, _) {});
      await c.read(materialsViewModelProvider('o1').future);

      await c.read(provider.notifier).delete('m1');
      expect(materials.deleted, ['m1']);
      expect(c.read(provider).errorMessage, isNull);
      final list = await c.read(materialsViewModelProvider('o1').future);
      expect(list.map((m) => m.id), ['m2']);

      materials.deleteResult = const Err(NotFoundFailure());
      await c.read(provider.notifier).delete('m9');
      expect(
        c.read(provider).errorMessage,
        'This item was not found or you do not have access to it.',
      );
      expect(c.read(provider).busy, isFalse);
    });
  });

  group('AssignmentFormViewModel', () {
    late FakeAssignmentRepository assignments;
    late ProviderContainer container;

    setUp(() {
      assignments = FakeAssignmentRepository([assignment('a1')]);
      container = _container([
        assignmentRepositoryProvider.overrideWithValue(assignments),
      ]);
    });

    final due = DateTime.utc(2026, 12, 1, 12);

    test(
      'create (no assignment id) posts the fields and reloads the list',
      () async {
        final provider = assignmentFormViewModelProvider('o1', null);
        container.listen(provider, (_, _) {});
        container.listen(assignmentsViewModelProvider('o1'), (_, _) {});
        await container.read(assignmentsViewModelProvider('o1').future);
        await container
            .read(provider.notifier)
            .submit(
              title: '  Essay 2 ',
              instructions: ' Write.  ',
              dueAt: due,
              maxMarkText: '99.5',
            );
        final state = container.read(provider);
        expect(state.saved?.id, 'a-new');
        expect(state.submitting, isFalse);
        expect(assignments.created, hasLength(1));
        expect(assignments.updated, isEmpty);
        final input = assignments.created.single;
        expect(input.title, 'Essay 2');
        expect(input.instructions, 'Write.');
        expect(input.dueAt, due);
        expect(input.maxMark, 99.5);
        final list = await container.read(
          assignmentsViewModelProvider('o1').future,
        );
        expect(list.map((a) => a.id), contains('a-new'));
      },
    );

    test('edit (with an assignment id) puts to that assignment', () async {
      final provider = assignmentFormViewModelProvider('o1', 'a1');
      container.listen(provider, (_, _) {});
      await container
          .read(provider.notifier)
          .submit(
            title: 'Renamed',
            instructions: '',
            dueAt: due.toLocal(),
            maxMarkText: '50',
          );
      expect(assignments.created, isEmpty);
      expect(assignments.updated.single.$1, 'a1');
      final input = assignments.updated.single.$2;
      expect(input.title, 'Renamed');
      // An empty instructions text clears them (null).
      expect(input.instructions, isNull);
      // A local time is converted to UTC.
      expect(input.dueAt.isUtc, isTrue);
      expect(input.dueAt, due);
      expect(container.read(provider).saved?.title, 'Renamed');
    });

    test('local checks: required title, due date range, max mark', () async {
      final provider = assignmentFormViewModelProvider('o1', null);
      container.listen(provider, (_, _) {});
      final vm = container.read(provider.notifier);
      await vm.submit(
        title: '  ',
        instructions: 'x' * 8001,
        dueAt: null,
        maxMarkText: '0',
      );
      var state = container.read(provider);
      expect(state.titleError, 'Title is required');
      expect(state.instructionsError, 'Max 8000 characters');
      expect(state.dueAtError, isNotNull);
      expect(state.maxMarkError, isNotNull);
      await vm.submit(
        title: 'x' * 201,
        instructions: '',
        dueAt: DateTime.utc(2101),
        maxMarkText: '1000',
      );
      state = container.read(provider);
      expect(state.titleError, 'Max 200 characters');
      expect(state.dueAtError, contains('2000 and 2100'));
      expect(state.maxMarkError, contains('999.99'));
      expect(assignments.created, isEmpty);
    });

    test('400 field errors go under the fields', () async {
      final provider = assignmentFormViewModelProvider('o1', null);
      container.listen(provider, (_, _) {});
      assignments.saveFailure = const ValidationFailure({
        'title': ['Bad title.'],
        'dueAt': ['Bad date.'],
        'maxMark': ['Bad mark.'],
      });
      await container
          .read(provider.notifier)
          .submit(title: 'a', instructions: '', dueAt: due, maxMarkText: '1');
      final state = container.read(provider);
      expect(state.titleError, 'Bad title.');
      expect(state.dueAtError, 'Bad date.');
      expect(state.maxMarkError, 'Bad mark.');
      expect(state.errorMessage, isNull);
      expect(state.saved, isNull);
    });

    test('404 on edit gives the not-found message', () async {
      final provider = assignmentFormViewModelProvider('o1', 'a9');
      container.listen(provider, (_, _) {});
      assignments.saveFailure = const NotFoundFailure();
      await container
          .read(provider.notifier)
          .submit(title: 'a', instructions: '', dueAt: due, maxMarkText: '1');
      expect(
        container.read(provider).errorMessage,
        'This item was not found or you do not have access to it.',
      );
    });
  });

  group('AnnouncementFormViewModel and DeleteAnnouncementViewModel', () {
    test('create posts {title, body} trimmed and reloads', () async {
      final repo = FakeOfferingAnnouncementRepository([announcement(1)]);
      final c = _container([
        offeringAnnouncementRepositoryProvider.overrideWithValue(repo),
      ]);
      final provider = announcementFormViewModelProvider('o1');
      c.listen(provider, (_, _) {});
      c.listen(offeringAnnouncementsViewModelProvider('o1'), (_, _) {});
      await c.read(offeringAnnouncementsViewModelProvider('o1').future);
      await c
          .read(provider.notifier)
          .submit(title: ' Hello ', body: ' Line 1\nLine 2 ');
      expect(repo.created.single, ('Hello', 'Line 1\nLine 2'));
      expect(c.read(provider).created?.id, 'an-new');
      final page = await c.read(
        offeringAnnouncementsViewModelProvider('o1').future,
      );
      expect(page.items.first.title, 'Hello');
    });

    test('required fields and limits are checked first', () async {
      final repo = FakeOfferingAnnouncementRepository([]);
      final c = _container([
        offeringAnnouncementRepositoryProvider.overrideWithValue(repo),
      ]);
      final provider = announcementFormViewModelProvider('o1');
      c.listen(provider, (_, _) {});
      final vm = c.read(provider.notifier);
      await vm.submit(title: ' ', body: '');
      expect(c.read(provider).titleError, 'Title is required');
      expect(c.read(provider).bodyError, 'Message is required');
      await vm.submit(title: 'x' * 201, body: 'y' * 10001);
      expect(c.read(provider).titleError, 'Max 200 characters');
      expect(c.read(provider).bodyError, 'Max 10000 characters');
      expect(repo.created, isEmpty);
    });

    test('delete reloads, and an error gives a fixed message', () async {
      final repo = FakeOfferingAnnouncementRepository([
        announcement(1),
        announcement(2),
      ]);
      final c = _container([
        offeringAnnouncementRepositoryProvider.overrideWithValue(repo),
      ]);
      final provider = deleteAnnouncementViewModelProvider('o1');
      c.listen(provider, (_, _) {});
      c.listen(offeringAnnouncementsViewModelProvider('o1'), (_, _) {});
      await c.read(offeringAnnouncementsViewModelProvider('o1').future);
      await c.read(provider.notifier).delete('an1');
      expect(repo.deleted, ['an1']);
      final page = await c.read(
        offeringAnnouncementsViewModelProvider('o1').future,
      );
      expect(page.items.map((a) => a.id), ['an2']);

      repo.deleteResult = const Err(ForbiddenFailure());
      await c.read(provider.notifier).delete('an2');
      expect(
        c.read(provider).errorMessage,
        'You do not have permission to do this.',
      );
    });
  });
}
