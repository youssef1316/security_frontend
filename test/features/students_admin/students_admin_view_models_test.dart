import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/features/students_admin/domain/entities/enrolment_status.dart';
import 'package:frontend/features/students_admin/students_admin_providers.dart';
import 'package:frontend/features/students_admin/students_admin_strings.dart';
import 'package:frontend/features/students_admin/presentation/viewmodels/admin_offering_provider.dart';
import 'package:frontend/features/students_admin/presentation/viewmodels/admin_offerings_view_model.dart';
import 'package:frontend/features/students_admin/presentation/viewmodels/change_enrolment_status_view_model.dart';
import 'package:frontend/features/students_admin/presentation/viewmodels/enrol_student_view_model.dart';
import 'package:frontend/features/students_admin/presentation/viewmodels/enrolment_filter_view_model.dart';
import 'package:frontend/features/students_admin/presentation/viewmodels/offering_enrolments_view_model.dart';
import 'package:frontend/features/students_admin/presentation/viewmodels/student_search_view_model.dart';

import 'students_admin_support.dart';

ProviderContainer _container(
  FakeStudentsAdminRepository repo, [
  List<Override> overrides = const [],
]) {
  final c = ProviderContainer(
    retry: (count, error) => null,
    overrides: [
      studentsAdminRepositoryProvider.overrideWithValue(repo),
      ...overrides,
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('AdminOfferingsViewModel and adminOffering', () {
    test('the offerings come page by page', () async {
      final repo = FakeStudentsAdminRepository(
        offerings: [for (var i = 0; i < 25; i++) adminOffering('o$i')],
      );
      final c = _container(repo);
      c.listen(adminOfferingsViewModelProvider, (_, _) {});
      final first = await c.read(adminOfferingsViewModelProvider.future);
      expect(first.items, hasLength(20));
      await c.read(adminOfferingsViewModelProvider.notifier).goToPage(2);
      expect(
        c.read(adminOfferingsViewModelProvider).requireValue.items,
        hasLength(5),
      );
      expect(repo.offeringCalls, ['1 20', '2 20']);
    });

    test('a failure is kept as the error of the state', () async {
      final repo = FakeStudentsAdminRepository()
        ..offeringsFailure = const ForbiddenFailure();
      final c = _container(repo);
      c.listen(adminOfferingsViewModelProvider, (_, _) {});
      await expectLater(
        c.read(adminOfferingsViewModelProvider.future),
        throwsA(const ForbiddenFailure()),
      );
    });

    test('the header is found in the list, or not found', () async {
      final repo = FakeStudentsAdminRepository(
        offerings: [adminOffering('o1', code: 'CS9')],
      );
      final c = _container(repo);
      final found = adminOfferingHeaderProvider('o1');
      c.listen(found, (_, _) {});
      expect((await c.read(found.future)).courseCode, 'CS9');
      final missing = adminOfferingHeaderProvider('zz');
      c.listen(missing, (_, _) {});
      await expectLater(
        c.read(missing.future),
        throwsA(const NotFoundFailure()),
      );
    });
  });

  group('OfferingEnrolmentsViewModel', () {
    late FakeStudentsAdminRepository repo;
    late ProviderContainer container;
    final list = offeringEnrolmentsViewModelProvider('o1');

    setUp(() {
      repo = FakeStudentsAdminRepository(
        enrolments: [
          for (var i = 0; i < 25; i++)
            enrolment(
              'e$i',
              status: i < 5
                  ? EnrolmentStatus.withdrawn
                  : EnrolmentStatus.active,
            ),
          enrolment('x1', offeringId: 'o2'),
        ],
      );
      container = _container(repo);
      container.listen(list, (_, _) {});
    });

    test('loads page 1 of the offering with no filter', () async {
      final page = await container.read(list.future);
      expect(page.items, hasLength(20));
      expect(page.totalCount, 25);
      final call = repo.enrolmentCalls.single;
      expect(call.offeringId, 'o1');
      expect(call.status, isNull);
      expect(call.page, 1);
      expect(call.pageSize, 20);
    });

    test('a status filter reloads from page 1 with ?status=', () async {
      await container.read(list.future);
      await container.read(list.notifier).goToPage(2);
      repo.enrolmentCalls.clear();
      container
          .read(enrolmentFilterProvider('o1').notifier)
          .select(EnrolmentStatus.withdrawn);
      final page = await container.read(list.future);
      expect(page.items, hasLength(5));
      expect(
        page.items.every((e) => e.status == EnrolmentStatus.withdrawn),
        isTrue,
      );
      final call = repo.enrolmentCalls.single;
      expect(call.status, EnrolmentStatus.withdrawn);
      expect(call.page, 1);
      // Back to All.
      container.read(enrolmentFilterProvider('o1').notifier).select(null);
      expect((await container.read(list.future)).totalCount, 25);
      expect(repo.enrolmentCalls.last.status, isNull);
    });

    test('paging keeps the filter', () async {
      container
          .read(enrolmentFilterProvider('o1').notifier)
          .select(EnrolmentStatus.active);
      await container.read(list.future);
      await container.read(list.notifier).goToPage(2);
      final call = repo.enrolmentCalls.last;
      expect(call.status, EnrolmentStatus.active);
      expect(call.page, 2);
    });

    test('reload keeps the current page', () async {
      await container.read(list.future);
      await container.read(list.notifier).goToPage(2);
      repo.enrolmentCalls.clear();
      await container.read(list.notifier).reload();
      expect(repo.enrolmentCalls.single.page, 2);
      expect(container.read(list).requireValue.page, 2);
    });

    test('reload steps back when the page is now past the end', () async {
      await container.read(list.future);
      await container.read(list.notifier).goToPage(2);
      // Everything on page 2 disappears.
      repo.enrolments = repo.enrolments.take(20).toList();
      await container.read(list.notifier).reload();
      expect(container.read(list).requireValue.page, 1);
      expect(container.read(list).requireValue.items, hasLength(20));
    });

    test('a failure is the error of the state', () async {
      repo.enrolmentsFailure = const NotFoundFailure();
      final c = _container(repo);
      c.listen(list, (_, _) {});
      await expectLater(c.read(list.future), throwsA(const NotFoundFailure()));
    });
  });

  group('ChangeEnrolmentStatusViewModel', () {
    late FakeStudentsAdminRepository repo;
    late ProviderContainer container;
    final provider = changeEnrolmentStatusViewModelProvider('o1');
    final list = offeringEnrolmentsViewModelProvider('o1');

    setUp(() {
      repo = FakeStudentsAdminRepository(
        enrolments: [
          enrolment('a'),
          enrolment('w', status: EnrolmentStatus.withdrawn),
          enrolment('c', status: EnrolmentStatus.completed),
        ],
      );
      container = _container(repo);
      container.listen(provider, (_, _) {});
      container.listen(list, (_, _) {});
    });

    Future<void> change(String id, EnrolmentStatus to) async {
      final page = await container.read(list.future);
      final row = page.items.firstWhere((e) => e.id == id);
      await container.read(provider.notifier).change(row, to);
    }

    test('active to withdrawn and to completed are sent, then the list '
        'reloads', () async {
      await change('a', EnrolmentStatus.withdrawn);
      expect(repo.changed.single, ('a', EnrolmentStatus.withdrawn));
      expect(container.read(provider).errorMessage, isNull);
      expect(container.read(provider).busy, isFalse);
      await settleMicrotasks();
      final rows = container.read(list).requireValue.items;
      expect(
        rows.firstWhere((e) => e.id == 'a').status,
        EnrolmentStatus.withdrawn,
      );
      await change('w', EnrolmentStatus.active);
      expect(repo.changed.last, ('w', EnrolmentStatus.active));
    });

    test('active to completed is sent', () async {
      await change('a', EnrolmentStatus.completed);
      expect(repo.changed.single, ('a', EnrolmentStatus.completed));
    });

    test(
      'a move D11 does not allow is refused here, with no request',
      () async {
        await change('c', EnrolmentStatus.active);
        await change('c', EnrolmentStatus.withdrawn);
        await change('w', EnrolmentStatus.completed);
        await change('a', EnrolmentStatus.active);
        expect(repo.changed, isEmpty);
        expect(
          container.read(provider).errorMessage,
          'This status change is not allowed.',
        );
      },
    );

    test('each 409 code has its fixed message', () async {
      final cases = {
        'enrolment.invalid_transition': 'This status change is not allowed.',
        'enrolment.self_grading':
            'This person is staff on this offering and cannot be enrolled.',
        'enrolment.student_not_eligible':
            'This student is not eligible (inactive or no longer a student).',
      };
      for (final entry in cases.entries) {
        repo.changeFailure = ConflictFailure(code: entry.key);
        await change('a', EnrolmentStatus.withdrawn);
        expect(
          container.read(provider).errorMessage,
          entry.value,
          reason: entry.key,
        );
      }
      // An unknown 409 code falls back to the general conflict message.
      repo.changeFailure = const ConflictFailure(code: 'something.new');
      await change('a', EnrolmentStatus.withdrawn);
      expect(
        container.read(provider).errorMessage,
        'This record was changed by someone else. Reload and try again.',
      );
    });

    test('404, 403 and a network error have fixed messages', () async {
      repo.changeFailure = const NotFoundFailure();
      await change('a', EnrolmentStatus.withdrawn);
      expect(
        container.read(provider).errorMessage,
        'This item was not found or you do not have access to it.',
      );
      repo.changeFailure = const ForbiddenFailure();
      await change('a', EnrolmentStatus.withdrawn);
      expect(
        container.read(provider).errorMessage,
        'You do not have permission to do this.',
      );
      repo.changeFailure = const NetworkFailure();
      await change('a', EnrolmentStatus.withdrawn);
      expect(container.read(provider).errorMessage, contains('Cannot reach'));
    });

    test('a 409 and a 404 reload the list, a 403 does not', () async {
      await container.read(list.future);
      repo.enrolmentCalls.clear();
      repo.changeFailure = const ConflictFailure(
        code: 'enrolment.invalid_transition',
      );
      await change('a', EnrolmentStatus.withdrawn);
      await settleMicrotasks();
      expect(repo.enrolmentCalls, hasLength(1));
      repo.changeFailure = const NotFoundFailure();
      await change('a', EnrolmentStatus.withdrawn);
      await settleMicrotasks();
      expect(repo.enrolmentCalls, hasLength(2));
      repo.changeFailure = const ForbiddenFailure();
      await change('a', EnrolmentStatus.withdrawn);
      await settleMicrotasks();
      expect(repo.enrolmentCalls, hasLength(2));
    });

    test('a second change while one runs is ignored', () async {
      final gate = Completer<void>();
      repo.gate = gate.future;
      final page = await container.read(list.future);
      final vm = container.read(provider.notifier);
      final first = vm.change(page.items.first, EnrolmentStatus.withdrawn);
      await settleMicrotasks();
      expect(container.read(provider).busy, isTrue);
      await vm.change(page.items[1], EnrolmentStatus.active);
      gate.complete();
      await first;
      expect(repo.changed, hasLength(1));
      expect(container.read(provider).busy, isFalse);
    });
  });

  group('EnrolStudentViewModel', () {
    late FakeStudentsAdminRepository repo;
    late ProviderContainer container;
    final provider = enrolStudentViewModelProvider('o1');
    final list = offeringEnrolmentsViewModelProvider('o1');

    setUp(() {
      repo = FakeStudentsAdminRepository(
        students: [
          lookup('s1', name: 'Pat'),
          lookup('s2', name: 'Sam'),
        ],
      );
      container = _container(repo);
      container.listen(provider, (_, _) {});
      container.listen(list, (_, _) {});
    });

    test('with nobody picked it asks to choose and sends nothing', () async {
      await container.read(provider.notifier).submit();
      expect(
        container.read(provider).selectionError,
        'Choose a student from the list.',
      );
      expect(repo.enrolled, isEmpty);
    });

    test('sends the picked student and reloads the list', () async {
      await container.read(list.future);
      final vm = container.read(provider.notifier)..select(lookup('s2'));
      await vm.submit();
      expect(repo.enrolled.single, ('o1', 's2'));
      final state = container.read(provider);
      expect(state.enrolled, isTrue);
      expect(state.errorMessage, isNull);
      expect(state.submitting, isFalse);
      await settleMicrotasks();
      final rows = container.read(list).requireValue.items;
      expect(rows.map((e) => e.studentId), ['s2']);
    });

    test('picking clears the old selection error', () async {
      final vm = container.read(provider.notifier);
      await vm.submit();
      vm.select(lookup('s1'));
      expect(container.read(provider).selectionError, isNull);
    });

    test('each code has its fixed message and the person stays picked', () async {
      final cases = <Failure, String>{
        const NotFoundFailure(code: 'student.target_not_found'):
            'This person cannot be enrolled.',
        const ConflictFailure(code: 'enrolment.self_grading'):
            'This person is staff on this offering and cannot be enrolled.',
        const ConflictFailure(
          code: 'enrolment.exists',
        ): 'This student already has an enrolment on this offering (any status).',
        const NotFoundFailure():
            'This item was not found or you do not have access to it.',
        const ValidationFailure({}): 'Please check the highlighted fields.',
        const ForbiddenFailure(): 'You do not have permission to do this.',
      };
      final vm = container.read(provider.notifier)..select(lookup('s1'));
      for (final entry in cases.entries) {
        repo.enrolFailure = entry.key;
        await vm.submit();
        final state = container.read(provider);
        expect(state.errorMessage, entry.value, reason: entry.key.toString());
        expect(state.enrolled, isFalse);
        expect(state.selected?.id, 's1');
      }
    });

    test('a second submit while one runs is ignored', () async {
      final gate = Completer<void>();
      repo.gate = gate.future;
      final vm = container.read(provider.notifier)..select(lookup('s1'));
      final first = vm.submit();
      await settleMicrotasks();
      expect(container.read(provider).submitting, isTrue);
      await vm.submit();
      gate.complete();
      await first;
      expect(repo.enrolled, hasLength(1));
    });
  });

  group('StudentSearchViewModel', () {
    late FakeStudentsAdminRepository repo;
    late ProviderContainer container;
    final provider = studentSearchViewModelProvider;

    setUp(() {
      repo = FakeStudentsAdminRepository(
        students: [
          lookup('s1', name: 'Alice Adams', universityId: 'A1'),
          lookup('s2', name: 'Alan Turing', universityId: 'A2'),
          lookup('s3', name: 'Bob Brown', universityId: 'B3'),
        ],
      );
      container = _container(repo, [
        studentSearchDebounceProvider.overrideWithValue(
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
      expect(repo.searches.single.page, 1);
    });

    test(
      'typing is debounced: one request for the last text, trimmed',
      () async {
        await wait();
        repo.searches.clear();
        container.read(provider.notifier)
          ..setQuery('a')
          ..setQuery('al')
          ..setQuery(' ali ');
        expect(repo.searches, isEmpty);
        await wait();
        expect(repo.searches, hasLength(1));
        expect(repo.searches.single.query, 'ali');
        expect(container.read(provider).results?.items.map((e) => e.id), [
          's1',
        ]);
      },
    );

    test('100 characters are sent, 101 are refused with no request', () async {
      await wait();
      repo.searches.clear();
      final vm = container.read(provider.notifier)..setQuery('x' * 100);
      await wait();
      expect(repo.searches.single.query, 'x' * 100);
      expect(container.read(provider).queryError, isNull);
      repo.searches.clear();
      vm.setQuery('x' * 101);
      await wait();
      expect(repo.searches, isEmpty);
      expect(
        container.read(provider).queryError,
        'Use at most 100 characters.',
      );
      expect(container.read(provider).loading, isFalse);
    });

    test('a control character is refused with no request', () async {
      await wait();
      repo.searches.clear();
      final vm = container.read(provider.notifier)..setQuery('al\u0007ice');
      await wait();
      expect(repo.searches, isEmpty);
      expect(
        container.read(provider).queryError,
        'The search text must not contain control characters.',
      );
      // Paging is also blocked while the text is refused.
      await vm.goToPage(2);
      expect(repo.searches, isEmpty);
    });

    test(
      'a good text after a refused one clears the error and searches',
      () async {
        await wait();
        repo.searches.clear();
        final vm = container.read(provider.notifier)..setQuery('a\u0000');
        await wait();
        vm.setQuery('bob');
        await wait();
        expect(container.read(provider).queryError, isNull);
        expect(repo.searches.single.query, 'bob');
        expect(container.read(provider).results?.items.single.id, 's3');
      },
    );

    test(
      'a request on the way is dropped when the text becomes invalid',
      () async {
        await wait();
        repo.searches.clear();
        final vm = container.read(provider.notifier)..setQuery('al');
        await wait(30); // the request starts
        vm.setQuery('x' * 101);
        await wait();
        expect(container.read(provider).queryError, isNotNull);
        expect(container.read(provider).loading, isFalse);
      },
    );

    test('paging asks for the page', () async {
      await wait();
      repo.searches.clear();
      await container.read(provider.notifier).goToPage(2);
      expect(repo.searches.single.page, 2);
    });

    test('a failed search shows a fixed message', () async {
      final failing = FakeStudentsAdminRepository()
        ..searchFailure = const ForbiddenFailure();
      final c = _container(failing);
      c.listen(provider, (_, _) {});
      await wait();
      expect(
        c.read(provider).errorMessage,
        'You do not have permission to do this.',
      );
      expect(c.read(provider).results, isNull);
    });
  });

  test('studentsAdminMessage never returns server text', () {
    expect(
      studentsAdminMessage(
        const ValidationFailure({
          'studentId': ['raw server text'],
        }),
      ),
      'Please check the highlighted fields.',
    );
    expect(
      studentsAdminMessage(const ServerFailure('abc')),
      'Something went wrong. Reference: abc',
    );
    expect(
      studentsAdminMessage(const ConflictFailure(code: 'enrolment.exists')),
      StudentsAdminStrings.alreadyEnrolled,
    );
    expect(
      studentsAdminMessage(const NetworkFailure()),
      contains('Cannot reach the server'),
    );
  });
}
