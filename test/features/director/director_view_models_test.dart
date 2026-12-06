import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/network/paged.dart';
import 'package:frontend/features/assignments/assignments_providers.dart';
import 'package:frontend/features/courses/courses_providers.dart';
import 'package:frontend/features/director/director_providers.dart';
import 'package:frontend/features/director/director_strings.dart';
import 'package:frontend/features/director/domain/entities/course.dart';
import 'package:frontend/features/director/domain/entities/staff.dart';
import 'package:frontend/features/director/domain/semester.dart';
import 'package:frontend/features/director/presentation/viewmodels/assign_staff_view_model.dart';
import 'package:frontend/features/director/presentation/viewmodels/create_course_view_model.dart';
import 'package:frontend/features/director/presentation/viewmodels/create_offering_view_model.dart';
import 'package:frontend/features/director/presentation/viewmodels/course_department_provider.dart';
import 'package:frontend/features/director/presentation/viewmodels/directed_offerings_view_model.dart';
import 'package:frontend/features/director/presentation/viewmodels/director_assignment_detail_view_model.dart';
import 'package:frontend/features/director/presentation/viewmodels/end_staff_assignment_view_model.dart';
import 'package:frontend/features/director/presentation/viewmodels/offering_staff_view_model.dart';
import 'package:frontend/features/director/presentation/viewmodels/passing_grade_view_model.dart';
import 'package:frontend/features/director/presentation/viewmodels/staff_search_view_model.dart';
import 'package:frontend/features/grades/domain/entities/submission_grade.dart';
import 'package:frontend/features/grades/grades_providers.dart';
import 'package:frontend/features/grades/presentation/viewmodels/director_grade_edit_view_model.dart';
import 'package:frontend/features/submissions/presentation/viewmodels/assignment_submissions_view_model.dart';
import 'package:frontend/features/submissions/submissions_providers.dart';

import '../../support/fakes.dart';
import '../../support/harness.dart' show makeUser;
import '../student_support.dart';
import 'director_support.dart';

ProviderContainer _container(List<Override> overrides) {
  final c = ProviderContainer(
    retry: (count, error) => null,
    overrides: overrides,
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('DirectorGradeEditViewModel', () {
    late FakeSubmissionRepository submissions;
    late FakeGradeRepository grades;
    late ProviderContainer container;
    final provider = directorGradeEditViewModelProvider('o1', 'a1', 's1');
    final table = assignmentSubmissionsViewModelProvider('o1', 'a1');
    final published = submissionGrade(
      's1',
      mark: 80,
      status: GradeStatus.published,
      feedback: 'Good work',
      etag: '"5"',
    );

    setUp(() {
      submissions = FakeSubmissionRepository()
        ..staffItems = [staffSubmission('s1', grade: published)];
      grades = FakeGradeRepository(const [], linked: submissions);
      container = _container([
        gradeRepositoryProvider.overrideWithValue(grades),
        submissionRepositoryProvider.overrideWithValue(submissions),
      ]);
      container.listen(provider, (_, _) {});
      container.listen(table, (_, _) {});
    });

    Future<void> openTable() => container.read(table.future);

    Future<void> save({
      String mark = '80',
      String feedback = 'Good work',
      SubmissionGrade? original,
    }) => container
        .read(provider.notifier)
        .save(
          markText: mark,
          feedbackText: feedback,
          original: original ?? published,
          maxMark: 100,
        );

    test('sends only the changed mark with the etag, then the row gets the '
        'new etag', () async {
      await openTable();
      await save(mark: ' 91.5 ');
      final call = grades.edited.single;
      expect(call.submissionId, 's1');
      expect(call.etag, '"5"');
      expect(call.edit.mark, 91.5);
      expect(call.edit.feedback, isNull);
      final state = container.read(provider);
      expect(state.saving, isFalse);
      expect(state.saved?.etag, '"101"');
      expect(state.saved?.isPublished, isTrue);
      // The row has the new grade and etag with no second request.
      final row = container.read(table).requireValue.items.single;
      expect(row.grade?.etag, '"101"');
      expect(row.grade?.mark, 91.5);
      expect(submissions.staffCalls, hasLength(1));
    });

    test('a cleared feedback is sent as an empty string, the same mark is '
        'left out', () async {
      await openTable();
      await save(feedback: '   ');
      final edit = grades.edited.single.edit;
      expect(edit.mark, isNull);
      expect(edit.feedback, '');
      expect(container.read(provider).saved?.feedback, isNull);
    });

    test(
      'a changed feedback is trimmed and sent, an unchanged one is not',
      () async {
        await openTable();
        await save(feedback: '  Better  ');
        expect(grades.edited.single.edit.feedback, 'Better');
        expect(grades.edited.single.edit.mark, isNull);
        // Same text with other spaces: nothing changed.
        container.invalidate(provider);
        await save(feedback: '  Good work ');
        expect(grades.edited, hasLength(1));
      },
    );

    test('nothing changed: a message and no request', () async {
      await openTable();
      await save();
      expect(grades.edited, isEmpty);
      expect(
        container.read(provider).errorMessage,
        'Change the mark or the feedback first.',
      );
    });

    test('a bad mark is refused before any request', () async {
      await openTable();
      await save(mark: '101');
      expect(grades.edited, isEmpty);
      expect(container.read(provider).markError, isNotNull);
      await save(mark: 'abc');
      expect(container.read(provider).markError, 'Enter a number');
      await save(mark: '90.123');
      expect(container.read(provider).markError, 'At most 2 decimal places');
    });

    test('a second edit uses the etag of the first answer', () async {
      await openTable();
      await save(mark: '90');
      final fresh = container.read(table).requireValue.items.single.grade!;
      container.invalidate(provider);
      container.listen(provider, (_, _) {});
      await save(mark: '95', original: fresh);
      expect(grades.edited.map((e) => e.etag), ['"5"', '"101"']);
    });

    test('409 grade.version_conflict reloads the table and says why', () async {
      await openTable();
      grades.editFailure = const ConflictFailure(
        code: 'grade.version_conflict',
      );
      await save(mark: '70');
      final state = container.read(provider);
      expect(state.reloaded, isTrue);
      expect(state.saved, isNull);
      expect(
        state.errorMessage,
        'This grade was changed by someone else. Reload and try again.',
      );
      await container.read(table.future);
      expect(submissions.staffCalls.length, greaterThanOrEqualTo(2));
    });

    test('428 grade.if_match_required reloads', () async {
      await openTable();
      grades.editFailure = const PreconditionRequiredFailure(
        code: 'grade.if_match_required',
      );
      await save(mark: '70');
      final state = container.read(provider);
      expect(state.reloaded, isTrue);
      expect(state.errorMessage, 'Reload and try again.');
      expect(submissions.staffCalls.length, greaterThanOrEqualTo(2));
    });

    test('409 grade.not_published shows its message and reloads', () async {
      await openTable();
      grades.editFailure = const ConflictFailure(code: 'grade.not_published');
      await save(mark: '70');
      final state = container.read(provider);
      expect(state.reloaded, isTrue);
      expect(state.errorMessage, 'Only published grades can be edited.');
    });

    test('404 is stale too', () async {
      await openTable();
      grades.editFailure = const NotFoundFailure();
      await save(mark: '70');
      expect(container.read(provider).reloaded, isTrue);
    });

    test(
      '400 field errors go under the fields, the editor stays open',
      () async {
        await openTable();
        grades.editFailure = const ValidationFailure({
          'mark': ['The mark is too high.'],
          'feedback': ['Too long.'],
        });
        await save(mark: '70', feedback: 'x');
        final state = container.read(provider);
        expect(state.markError, 'The mark is too high.');
        expect(state.feedbackError, 'Too long.');
        expect(state.errorMessage, isNull);
        expect(state.reloaded, isFalse);
      },
    );

    test('a domain 400 code gives the range message', () async {
      await openTable();
      grades.editFailure = const ValidationFailure(
        {},
        code: 'grade.mark_out_of_range',
      );
      await save(mark: '70');
      expect(container.read(provider).markError, 'Must be between 0 and 100');
    });

    test('a 403 keeps the editor open with a fixed message', () async {
      await openTable();
      grades.editFailure = const ForbiddenFailure();
      await save(mark: '70');
      final state = container.read(provider);
      expect(state.errorMessage, 'You do not have permission to do this.');
      expect(state.reloaded, isFalse);
    });

    test('a second save while one runs is ignored', () async {
      await openTable();
      final gate = Completer<void>();
      grades.gate = gate.future;
      final first = save(mark: '70');
      await settleMicrotasks();
      expect(container.read(provider).saving, isTrue);
      await save(mark: '71');
      gate.complete();
      await first;
      expect(grades.edited, hasLength(1));
    });
  });

  group('CreateCourseViewModel', () {
    late FakeDirectorRepository repo;
    late ProviderContainer container;
    final provider = createCourseViewModelProvider;

    setUp(() {
      repo = FakeDirectorRepository();
      container = _container([
        directorRepositoryProvider.overrideWithValue(repo),
      ]);
      container.listen(provider, (_, _) {});
    });

    Future<void> submit({
      String code = ' cs101 ',
      String title = ' Intro ',
      String credits = '15',
      String description = '',
      String? programme,
    }) => container
        .read(provider.notifier)
        .submit(
          code: code,
          title: title,
          creditsText: credits,
          description: description,
          programmeId: programme,
        );

    test(
      '201 gives the new course id and sends trimmed, upper case fields',
      () async {
        await submit(description: '  About  ', programme: 'p1');
        final state = container.read(provider);
        expect(state.createdCourseId, 'c-new');
        expect(state.submitting, isFalse);
        final input = repo.courses.single;
        expect(input.code, 'CS101');
        expect(input.title, 'Intro');
        expect(input.credits, 15);
        expect(input.description, 'About');
        expect(input.programmeId, 'p1');
      },
    );

    test('an empty description is null', () async {
      await submit();
      expect(repo.courses.single.description, isNull);
    });

    test('the fields are checked first', () async {
      await submit(code: 'c', title: ' ', credits: '0');
      final state = container.read(provider);
      expect(repo.courses, isEmpty);
      expect(state.codeError, isNotNull);
      expect(state.titleError, 'Title is required');
      expect(state.creditsError, 'Between 1 and 120');
      await submit(credits: '121');
      expect(container.read(provider).creditsError, 'Between 1 and 120');
      await submit(title: 'x' * 201);
      expect(container.read(provider).titleError, 'Max 200 characters');
      await submit(description: 'x' * 4001);
      expect(container.read(provider).descriptionError, 'Max 4000 characters');
      expect(repo.courses, isEmpty);
    });

    test('409 shows "code already used" under the code', () async {
      repo.createCourseFailure = const ConflictFailure(
        code: 'course.code_taken',
      );
      await submit();
      final state = container.read(provider);
      expect(state.codeError, 'This course code is already used.');
      expect(state.createdCourseId, isNull);
      expect(state.errorMessage, isNull);
    });

    test('400 field errors go under the fields', () async {
      repo.createCourseFailure = const ValidationFailure({
        'programmeId': ['The programme does not belong to this department.'],
        'title': ['Bad title.'],
      });
      await submit();
      final state = container.read(provider);
      expect(
        state.programmeError,
        'The programme does not belong to this department.',
      );
      expect(state.titleError, 'Bad title.');
      expect(state.errorMessage, isNull);
    });

    test('403 and network errors give a fixed message', () async {
      repo.createCourseFailure = const ForbiddenFailure();
      await submit();
      expect(
        container.read(provider).errorMessage,
        'You do not have permission to do this.',
      );
      repo.createCourseFailure = const NetworkFailure();
      await submit();
      expect(container.read(provider).errorMessage, contains('Cannot reach'));
    });

    test('422 no department is a clear message (not a field error)', () async {
      repo.createCourseFailure = const ValidationFailure(
        {},
        code: 'course_director.no_department',
      );
      await submit();
      final state = container.read(provider);
      expect(state.errorMessage, contains('no department'));
      expect(state.codeError, isNull);
      expect(state.createdCourseId, isNull);
    });

    test('a second submit while one runs is ignored', () async {
      final gate = Completer<void>();
      final slow = _SlowDirector(repo, gate.future);
      final c = _container([
        directorRepositoryProvider.overrideWithValue(slow),
      ]);
      c.listen(provider, (_, _) {});
      final first = c
          .read(provider.notifier)
          .submit(
            code: 'CS101',
            title: 'Intro',
            creditsText: '15',
            description: '',
            programmeId: null,
          );
      await settleMicrotasks();
      expect(c.read(provider).submitting, isTrue);
      await c
          .read(provider.notifier)
          .submit(
            code: 'CS102',
            title: 'Other',
            creditsText: '15',
            description: '',
            programmeId: null,
          );
      gate.complete();
      await first;
      expect(repo.courses, hasLength(1));
    });
  });

  group('CreateOfferingViewModel', () {
    late FakeDirectorRepository repo;
    late FakeSessionController session;
    late ProviderContainer container;
    final provider = createOfferingViewModelProvider('c1');

    setUp(() {
      repo = FakeDirectorRepository();
      session = FakeSessionController(SessionSignedIn(directorOf('o1')));
      container = _container([
        directorRepositoryProvider.overrideWithValue(repo),
        sessionControllerProvider.overrideWith(() => session),
        offeringRepositoryProvider.overrideWithValue(FakeOfferingRepository()),
      ]);
      container.listen(provider, (_, _) {});
    });

    Future<void> submit({
      String year = ' 2026/27 ',
      Semester? semester = Semester.semester1,
      String passingGrade = '50',
    }) => container
        .read(provider.notifier)
        .submit(
          academicYear: year,
          semester: semester,
          passingGradeText: passingGrade,
        );

    test('201 is created, the director list reloads and the session is '
        'read again', () async {
      await submit(passingGrade: ' 62.5 ');
      expect(container.read(provider).created, isTrue);
      final (courseId, input) = repo.offerings.single;
      expect(courseId, 'c1');
      expect(input.academicYear, '2026/27');
      expect(input.semester, Semester.semester1);
      expect(input.passingGrade, 62.5);
      expect(session.refreshes, 1);
    });

    test('the fields are checked first', () async {
      await submit(year: '2026/28', semester: null);
      final state = container.read(provider);
      expect(state.academicYearError, isNotNull);
      expect(state.termError, 'Choose a semester');
      await submit(year: 'abc');
      expect(container.read(provider).academicYearError, isNotNull);
      expect(repo.offerings, isEmpty);
    });

    test('the passing grade must be a number from 0 to 100', () async {
      await submit(passingGrade: '101');
      expect(container.read(provider).passingGradeError, isNotNull);
      await submit(passingGrade: '');
      expect(container.read(provider).passingGradeError, 'Enter a number');
      await submit(passingGrade: '-5');
      expect(container.read(provider).passingGradeError, isNotNull);
      expect(repo.offerings, isEmpty);
      await submit(passingGrade: '0');
      expect(repo.offerings.single.$2.passingGrade, 0);
    });

    test('409 is a clear message', () async {
      repo.createOfferingFailure = const ConflictFailure(
        code: 'offering.exists',
      );
      await submit();
      final state = container.read(provider);
      expect(
        state.errorMessage,
        'An offering for this course, year and term already exists.',
      );
      expect(state.created, isFalse);
      expect(session.refreshes, 0);
    });

    test('404 says the course is not found or not yours', () async {
      repo.createOfferingFailure = const NotFoundFailure(
        code: 'course.not_found',
      );
      await submit();
      expect(
        container.read(provider).errorMessage,
        'This course was not found, or it is not yours.',
      );
    });

    test('400 field errors go under the fields', () async {
      repo.createOfferingFailure = const ValidationFailure({
        'academicYear': ['Wrong year.'],
        'passingGrade': ['Too high.'],
      });
      await submit();
      final state = container.read(provider);
      expect(state.academicYearError, 'Wrong year.');
      expect(state.passingGradeError, 'Too high.');
      expect(state.errorMessage, isNull);
    });
  });

  group('AssignStaffViewModel', () {
    late FakeDirectorRepository repo;
    late ProviderContainer container;
    final provider = assignStaffViewModelProvider('o1');
    final clock = DateTime.utc(2026, 11, 22, 12);

    setUp(() {
      repo = FakeDirectorRepository(
        staff: [staffMember('u9')],
        people: [person('u1')],
      );
      container = _container([
        directorRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => clock),
      ]);
      container.listen(provider, (_, _) {});
    });

    test('assigns the picked person with role and end time as UTC, then the '
        'staff list reloads', () async {
      final list = offeringStaffViewModelProvider('o1');
      container.listen(list, (_, _) {});
      expect(await container.read(list.future), hasLength(1));
      final vm = container.read(provider.notifier);
      vm.setRole(StaffRole.lecturer);
      vm.select(person('u1'));
      final until = DateTime(2027, 3, 1, 9);
      await vm.submit(validUntil: until);
      expect(container.read(provider).assigned, isTrue);
      final (offeringId, input) = repo.assigned.single;
      expect(offeringId, 'o1');
      expect(input.userId, 'u1');
      expect(input.role, StaffRole.lecturer);
      expect(input.validUntil, until.toUtc());
      expect(input.validUntil!.isUtc, isTrue);
      expect(await container.read(list.future), hasLength(2));
    });

    test('no end time is sent as null', () async {
      final vm = container.read(provider.notifier)..select(person('u1'));
      await vm.submit();
      expect(repo.assigned.single.$2.validUntil, isNull);
    });

    test(
      'a person must be picked, and the end time must be in the future',
      () async {
        final vm = container.read(provider.notifier);
        await vm.submit();
        expect(
          container.read(provider).selectionError,
          'Choose a person from the list.',
        );
        vm.select(person('u1'));
        await vm.submit(validUntil: clock.subtract(const Duration(minutes: 1)));
        expect(
          container.read(provider).validUntilError,
          'Choose a time in the future.',
        );
        await vm.submit(validUntil: clock);
        expect(container.read(provider).validUntilError, isNotNull);
        expect(repo.assigned, isEmpty);
      },
    );

    test('changing the role clears the person', () {
      final vm = container.read(provider.notifier)..select(person('u1'));
      expect(container.read(provider).selected?.id, 'u1');
      vm.setRole(StaffRole.lecturer);
      expect(container.read(provider).selected, isNull);
      expect(container.read(provider).role, StaffRole.lecturer);
    });

    test('409 staff.self_grading shows its message', () async {
      repo.assignFailure = const ConflictFailure(code: 'staff.self_grading');
      final vm = container.read(provider.notifier)..select(person('u1'));
      await vm.submit();
      expect(
        container.read(provider).errorMessage,
        'This person is a student of this offering and cannot also be staff.',
      );
      expect(container.read(provider).assigned, isFalse);
      expect(container.read(provider).selected?.id, 'u1');
    });

    test('another 409 means already assigned', () async {
      repo.assignFailure = const ConflictFailure(
        code: 'staff.already_assigned',
      );
      final vm = container.read(provider.notifier)..select(person('u1'));
      await vm.submit();
      expect(
        container.read(provider).errorMessage,
        'This person already has this role on the offering.',
      );
      repo.assignFailure = const ConflictFailure();
      await vm.submit();
      expect(
        container.read(provider).errorMessage,
        DirectorStrings.alreadyAssigned,
      );
    });

    test('404 says the person cannot be assigned', () async {
      repo.assignFailure = const NotFoundFailure(
        code: 'staff.target_not_found',
      );
      final vm = container.read(provider.notifier)..select(person('u1'));
      await vm.submit();
      expect(
        container.read(provider).errorMessage,
        'This person cannot be assigned.',
      );
    });

    test('400 puts the end time message under the field', () async {
      repo.assignFailure = const ValidationFailure({
        'validUntil': ["'Valid Until' must be in the future."],
      });
      final vm = container.read(provider.notifier)..select(person('u1'));
      await vm.submit(validUntil: DateTime(2027, 3, 1));
      final state = container.read(provider);
      expect(state.validUntilError, "'Valid Until' must be in the future.");
      expect(state.errorMessage, isNull);
      repo.assignFailure = const ValidationFailure({});
      await vm.submit();
      expect(
        container.read(provider).errorMessage,
        'Please check the highlighted fields.',
      );
    });

    test('a second submit while one runs is ignored', () async {
      final gate = Completer<void>();
      final slow = _SlowDirector(repo, gate.future);
      final c = _container([
        directorRepositoryProvider.overrideWithValue(slow),
        clockProvider.overrideWithValue(() => clock),
      ]);
      c.listen(provider, (_, _) {});
      final vm = c.read(provider.notifier)..select(person('u1'));
      final first = vm.submit();
      await settleMicrotasks();
      expect(c.read(provider).submitting, isTrue);
      await vm.submit();
      gate.complete();
      await first;
      expect(repo.assigned, hasLength(1));
    });
  });

  group('EndStaffAssignmentViewModel', () {
    late FakeDirectorRepository repo;
    late ProviderContainer container;
    final provider = endStaffAssignmentViewModelProvider('o1');
    final list = offeringStaffViewModelProvider('o1');

    setUp(() {
      repo = FakeDirectorRepository(
        staff: [
          staffMember('u1'),
          staffMember('u2', name: 'Lena', role: StaffRole.lecturer),
        ],
      );
      container = _container([
        directorRepositoryProvider.overrideWithValue(repo),
      ]);
      container.listen(provider, (_, _) {});
      container.listen(list, (_, _) {});
    });

    test('ends the assignment and reloads the list', () async {
      expect(await container.read(list.future), hasLength(2));
      await container.read(provider.notifier).end('u2', StaffRole.lecturer);
      expect(repo.ended.single, ('o1', 'u2', StaffRole.lecturer));
      expect(container.read(provider).errorMessage, isNull);
      expect(await container.read(list.future), hasLength(1));
    });

    test('404 shows a message and reloads', () async {
      await container.read(list.future);
      repo.endFailure = const NotFoundFailure();
      await container.read(provider.notifier).end('u1', StaffRole.ta);
      expect(
        container.read(provider).errorMessage,
        'This item was not found or you do not have access to it.',
      );
    });

    test('a second request while one runs is ignored', () async {
      final gate = Completer<void>();
      final slow = _SlowDirector(repo, gate.future);
      final c = _container([
        directorRepositoryProvider.overrideWithValue(slow),
      ]);
      c.listen(provider, (_, _) {});
      final first = c.read(provider.notifier).end('u1', StaffRole.ta);
      await settleMicrotasks();
      expect(c.read(provider).busy, isTrue);
      await c.read(provider.notifier).end('u2', StaffRole.lecturer);
      gate.complete();
      await first;
      expect(repo.ended, hasLength(1));
    });
  });

  group('StaffSearchViewModel', () {
    late FakeDirectorRepository repo;
    late ProviderContainer container;
    final provider = staffSearchViewModelProvider;

    setUp(() {
      repo = FakeDirectorRepository(
        people: [
          person('u1', name: 'Alice Adams', universityId: 'A1'),
          person('u2', name: 'Alan Turing', universityId: 'A2'),
          person('u3', name: 'Bob Brown', universityId: 'B3'),
        ],
      );
      container = _container([
        directorRepositoryProvider.overrideWithValue(repo),
        staffSearchDebounceProvider.overrideWithValue(
          const Duration(milliseconds: 20),
        ),
      ]);
      container.listen(provider, (_, _) {});
    });

    Future<void> wait([int ms = 80]) =>
        Future<void>.delayed(Duration(milliseconds: ms));

    test('loads the first page when it opens', () async {
      await wait();
      final state = container.read(provider);
      expect(state.results?.items, hasLength(3));
      expect(state.loading, isFalse);
      expect(repo.searches.single.query, isNull);
      expect(repo.searches.single.role, StaffRole.ta);
    });

    test('typing is debounced: one request for the last text', () async {
      await wait();
      repo.searches.clear();
      final vm = container.read(provider.notifier);
      vm
        ..setQuery('a')
        ..setQuery('al')
        ..setQuery(' ali ');
      expect(repo.searches, isEmpty);
      await wait();
      expect(repo.searches, hasLength(1));
      expect(repo.searches.single.query, 'ali');
      expect(repo.searches.single.page, 1);
      expect(container.read(provider).results?.items.map((e) => e.id), ['u1']);
    });

    test('a long query is cut to 100 characters', () async {
      await wait();
      repo.searches.clear();
      container.read(provider.notifier).setQuery('x' * 150);
      await wait();
      expect(repo.searches.single.query!.length, 100);
    });

    test('changing the role searches at once, with that role', () async {
      await wait();
      repo.searches.clear();
      container.read(provider.notifier).setRole(StaffRole.lecturer);
      await wait(5);
      expect(repo.searches.single.role, StaffRole.lecturer);
      expect(container.read(provider).role, StaffRole.lecturer);
    });

    test('paging asks for the page', () async {
      await wait();
      repo.searches.clear();
      await container.read(provider.notifier).goToPage(2);
      expect(repo.searches.single.page, 2);
    });

    test('a failed search shows a fixed message', () async {
      final c = _container([
        directorRepositoryProvider.overrideWithValue(_FailingSearch()),
      ]);
      c.listen(provider, (_, _) {});
      await wait();
      expect(
        c.read(provider).errorMessage,
        'You do not have permission to do this.',
      );
      expect(c.read(provider).results, isNull);
    });
  });

  group('PassingGradeViewModel', () {
    late FakeDirectorRepository repo;
    late ProviderContainer container;
    final provider = passingGradeViewModelProvider('o1');

    setUp(() {
      repo = FakeDirectorRepository();
      container = _container([
        directorRepositoryProvider.overrideWithValue(repo),
        offeringRepositoryProvider.overrideWithValue(FakeOfferingRepository()),
      ]);
      container.listen(provider, (_, _) {});
    });

    test(
      'a valid number is sent as a PATCH and the dialog may close',
      () async {
        await container.read(provider.notifier).submit(' 65.5 ');
        expect(repo.passingGrades.single, ('o1', 65.5));
        expect(container.read(provider).saved, isTrue);
      },
    );

    test('a number outside 0 to 100 is not sent', () async {
      await container.read(provider.notifier).submit('120');
      expect(container.read(provider).passingGradeError, isNotNull);
      await container.read(provider.notifier).submit('abc');
      expect(container.read(provider).passingGradeError, 'Enter a number');
      expect(repo.passingGrades, isEmpty);
      expect(container.read(provider).saved, isFalse);
    });

    test('400 goes under the field, 403 is a fixed message', () async {
      repo.passingGradeFailure = const ValidationFailure({
        'passingGrade': ['Must be between 0 and 100.'],
      });
      await container.read(provider.notifier).submit('50');
      expect(
        container.read(provider).passingGradeError,
        'Must be between 0 and 100.',
      );
      repo.passingGradeFailure = const ForbiddenFailure();
      await container.read(provider.notifier).submit('50');
      expect(
        container.read(provider).errorMessage,
        'You do not have permission to do this.',
      );
      expect(container.read(provider).saved, isFalse);
    });
  });

  group('courseDepartmentProvider', () {
    test('is the signed-in director\'s own department', () {
      final c = _container([
        sessionControllerProvider.overrideWith(
          () => FakeSessionController(
            SessionSignedIn(
              makeUser(departmentId: 'd1', departmentName: 'Computer Science'),
            ),
          ),
        ),
      ]);
      expect(
        c.read(courseDepartmentProvider),
        const CourseDepartment(id: 'd1', name: 'Computer Science'),
      );
    });

    test('is null when the user has no department', () {
      final c = _container([
        sessionControllerProvider.overrideWith(
          () => FakeSessionController(SessionSignedIn(makeUser())),
        ),
      ]);
      expect(c.read(courseDepartmentProvider), isNull);
    });
  });

  group('Semester', () {
    test('Semester 1 is 15 Sep to 15 Dec of the first year', () {
      expect(
        Semester.semester1.datesFor('2026/27'),
        SemesterDates(DateTime.utc(2026, 9, 15), DateTime.utc(2026, 12, 15)),
      );
    });

    test('Semester 2 is 15 Jan to 15 Apr of the second year', () {
      expect(
        Semester.semester2.datesFor('2026/27'),
        SemesterDates(DateTime.utc(2027, 1, 15), DateTime.utc(2027, 4, 15)),
      );
      // The century turn: 2099/00 has its second semester in 2100.
      expect(
        Semester.semester2.datesFor('2099/00'),
        SemesterDates(DateTime.utc(2100, 1, 15), DateTime.utc(2100, 4, 15)),
      );
    });

    test('an invalid academic year has no dates', () {
      expect(Semester.semester1.datesFor('2026/28'), isNull);
      expect(Semester.semester1.datesFor('2026'), isNull);
      expect(Semester.semester2.datesFor(''), isNull);
    });

    test('the API names are exactly Semester 1 and Semester 2', () {
      expect(Semester.fromApi('Semester 1'), Semester.semester1);
      expect(Semester.fromApi('Semester 2'), Semester.semester2);
      expect(Semester.fromApi('Term 1'), isNull);
    });
  });

  group('DirectedOfferingsViewModel and DirectorAssignmentDetailViewModel', () {
    test('the offerings come page by page', () async {
      final repo = FakeOfferingRepository(
        directed: [for (var i = 0; i < 25; i++) offering('o$i')],
      );
      final c = _container([
        offeringRepositoryProvider.overrideWithValue(repo),
      ]);
      c.listen(directedOfferingsViewModelProvider, (_, _) {});
      final first = await c.read(directedOfferingsViewModelProvider.future);
      expect(first.items, hasLength(20));
      await c.read(directedOfferingsViewModelProvider.notifier).goToPage(2);
      expect(
        c.read(directedOfferingsViewModelProvider).requireValue.items,
        hasLength(5),
      );
      expect(repo.calls, ['directed 1 20', 'directed 2 20']);
    });

    test('the detail is found in the D98 list, or not found', () async {
      final repo = FakeDirectorRepository(
        assignments: [directorAssignment('a1', title: 'Essay')],
      );
      final c = _container([
        directorRepositoryProvider.overrideWithValue(repo),
      ]);
      final found = directorAssignmentDetailViewModelProvider('o1', 'a1');
      c.listen(found, (_, _) {});
      expect((await c.read(found.future)).title, 'Essay');
      final missing = directorAssignmentDetailViewModelProvider('o1', 'zz');
      c.listen(missing, (_, _) {});
      await expectLater(
        c.read(missing.future),
        throwsA(const NotFoundFailure()),
      );
    });
  });
}

Future<void> settleMicrotasks() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Waits on [gate] in every write, then forwards to [inner].
class _SlowDirector extends FakeDirectorRepository {
  _SlowDirector(this.inner, this.gate);

  final FakeDirectorRepository inner;
  final Future<void> gate;

  @override
  Future<Result<CreatedCourse>> createCourse(CourseInput input) async {
    await gate;
    return inner.createCourse(input);
  }

  @override
  Future<Result<void>> assignStaff(
    String offeringId,
    StaffAssignmentInput input,
  ) async {
    await gate;
    return inner.assignStaff(offeringId, input);
  }

  @override
  Future<Result<void>> endStaffAssignment(
    String offeringId,
    String userId,
    StaffRole role,
  ) async {
    await gate;
    return inner.endStaffAssignment(offeringId, userId, role);
  }
}

class _FailingSearch extends FakeDirectorRepository {
  @override
  Future<Result<Paged<StaffDirectoryEntry>>> searchStaffDirectory({
    required StaffRole role,
    String? query,
    int? page,
    int? pageSize,
  }) async => const Err(ForbiddenFailure());
}
