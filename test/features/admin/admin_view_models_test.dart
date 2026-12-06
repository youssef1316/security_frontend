import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/failure_messages.dart';
import 'package:frontend/features/admin/admin_providers.dart';
import 'package:frontend/features/admin/admin_strings.dart';
import 'package:frontend/features/admin/domain/accounts_scope.dart';
import 'package:frontend/features/admin/domain/entities/admin_user.dart';
import 'package:frontend/features/admin/domain/entities/new_account_input.dart';
import 'package:frontend/features/admin/presentation/viewmodels/create_account_view_model.dart';
import 'package:frontend/features/admin/presentation/viewmodels/user_account_view_model.dart';
import 'package:frontend/features/admin/presentation/viewmodels/user_detail_view_model.dart';
import 'package:frontend/features/admin/presentation/viewmodels/user_profile_view_model.dart';
import 'package:frontend/features/admin/presentation/viewmodels/users_list_view_model.dart';
import 'package:frontend/features/admin/presentation/viewmodels/users_search_view_model.dart';
import 'package:frontend/features/announcements/announcements_providers.dart';
import 'package:frontend/features/announcements/presentation/viewmodels/delete_global_announcement_view_model.dart';
import 'package:frontend/features/announcements/presentation/viewmodels/global_announcement_form_view_model.dart';
import 'package:frontend/features/announcements/presentation/viewmodels/global_announcements_view_model.dart';

import '../../support/fakes.dart';
import '../../support/harness.dart';
import 'admin_support.dart';

ProviderContainer _container(
  FakeAdminRepository repo, {
  FakeSessionController? session,
  FakeGlobalAnnouncements? announcements,
}) {
  final a = announcements ?? FakeGlobalAnnouncements();
  final c = ProviderContainer(
    retry: (count, error) => null,
    overrides: [
      adminRepositoryProvider.overrideWithValue(repo),
      sessionControllerProvider.overrideWith(
        () =>
            session ??
            FakeSessionController(
              SessionSignedIn(
                makeUser(id: 'me', global: const {Role.systemAdmin}),
              ),
            ),
      ),
      announcementRepositoryProvider.overrideWithValue(a),
      globalAnnouncementAdminRepositoryProvider.overrideWithValue(a),
      userSearchDebounceProvider.overrideWithValue(
        const Duration(milliseconds: 5),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

UserAccountViewModel _account(ProviderContainer c, String id) {
  c.listen(userAccountViewModelProvider(id), (_, _) {});
  return c.read(userAccountViewModelProvider(id).notifier);
}

UserProfileViewModel _profile(ProviderContainer c, String id) {
  c.listen(userProfileViewModelProvider(id), (_, _) {});
  return c.read(userProfileViewModelProvider(id).notifier);
}

CreateAccountViewModel _create(ProviderContainer c) {
  c.listen(createAccountViewModelProvider(), (_, _) {});
  return c.read(createAccountViewModelProvider().notifier);
}

DeleteGlobalAnnouncementViewModel _delete(ProviderContainer c) {
  c.listen(deleteGlobalAnnouncementViewModelProvider, (_, _) {});
  return c.read(deleteGlobalAnnouncementViewModelProvider.notifier);
}

GlobalAnnouncementFormViewModel _form(ProviderContainer c) {
  c.listen(globalAnnouncementFormViewModelProvider, (_, _) {});
  return c.read(globalAnnouncementFormViewModelProvider.notifier);
}

/// Reads the state of every provider that could hold a temporary password and
/// checks that none of them shows it, in `toString()` or in a field.
void _expectNoSecret(ProviderContainer c, String userId) {
  final states = <Object?>[
    c.read(createAccountViewModelProvider()),
    c.read(userAccountViewModelProvider(userId)),
    c.read(userProfileViewModelProvider(userId)),
    c.read(usersSearchViewModelProvider()),
    c.read(usersListViewModelProvider()),
    c.read(userDetailViewModelProvider(userId)),
  ];
  for (final state in states) {
    expect(
      state.toString().contains(secretPassword),
      isFalse,
      reason: '$state',
    );
  }
  final create = c.read(createAccountViewModelProvider());
  final account = c.read(userAccountViewModelProvider(userId));
  final fields = <String?>[
    create.emailError,
    create.fullNameError,
    create.universityIdError,
    create.departmentError,
    create.roleError,
    create.errorMessage,
    account.errorMessage,
    account.notice,
  ];
  for (final f in fields) {
    expect(f?.contains(secretPassword) ?? false, isFalse);
  }
}

void main() {
  group('CreateAccountViewModel', () {
    test('sends the entered values, returns the secret only as the result, '
        'and keeps it out of every provider', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')]);
      final c = _container(repo);
      c.listen(usersListViewModelProvider(), (_, _) {});
      await c.read(usersListViewModelProvider().future);
      final vm = _create(c);
      final created = await vm.submit(
        email: ' new@example.com ',
        fullName: ' New Person ',
        marker: AccountMarker.lecturer,
        universityId: '',
        departmentId: 'd1',
      );
      expect(created, isNotNull);
      expect(created!.password.value, secretPassword);
      expect(repo.created.single.email, 'new@example.com');
      expect(repo.created.single.fullName, 'New Person');
      expect(repo.created.single.marker, AccountMarker.lecturer);
      expect(repo.created.single.universityId, isNull);
      expect(repo.created.single.departmentId, 'd1');
      expect(c.read(createAccountViewModelProvider()).submitting, isFalse);
      // The list starts again, so it shows the new account.
      final list = await c.read(usersListViewModelProvider().future);
      expect(list.items.first.email, 'new@example.com');
      _expectNoSecret(c, 'new-1');
      _expectNoSecret(c, 'u1');
    });

    test('a taken email goes under email, a taken university id under it, '
        'an unknown 409 under email with both named', () async {
      final repo = FakeAdminRepository();
      final c = _container(repo);
      final vm = _create(c);
      Future<CreateAccountState> run(String? code) async {
        repo.createFailure = ConflictFailure(code: code);
        expect(
          await vm.submit(
            email: 'a@example.com',
            fullName: 'A',
            marker: null,
            universityId: 'U1',
            departmentId: null,
          ),
          isNull,
        );
        return c.read(createAccountViewModelProvider());
      }

      var s = await run('user.email_taken');
      expect(s.emailError, AdminStrings.emailTaken);
      expect(s.universityIdError, isNull);
      s = await run('user.university_id_taken');
      expect(s.universityIdError, AdminStrings.universityIdTaken);
      expect(s.emailError, isNull);
      s = await run(null);
      expect(s.emailError, AdminStrings.emailOrIdTaken);
      s = await run('user.conflict');
      expect(s.emailError, AdminStrings.emailOrIdTaken);
      expect(s.errorMessage, isNull);
    });

    test('400 field errors go under their fields, other failures give one '
        'fixed message', () async {
      final repo = FakeAdminRepository()
        ..createFailure = const ValidationFailure({
          'email': ['bad email'],
          'departmentId': ['no such department'],
        });
      final c = _container(repo);
      final vm = _create(c);
      await vm.submit(
        email: 'a@example.com',
        fullName: 'A',
        marker: null,
        universityId: '',
        departmentId: 'd1',
      );
      var s = c.read(createAccountViewModelProvider());
      expect(s.emailError, 'bad email');
      expect(s.departmentError, 'no such department');
      expect(s.errorMessage, isNull);

      repo.createFailure = const ValidationFailure({
        'departmentId': ['x'],
      }, code: 'department.not_found');
      await vm.submit(
        email: 'a@example.com',
        fullName: 'A',
        marker: null,
        universityId: '',
        departmentId: 'd1',
      );
      s = c.read(createAccountViewModelProvider());
      expect(s.departmentError, AdminStrings.departmentNotFound);

      repo.createFailure = const ServerFailure('abc');
      await vm.submit(
        email: 'a@example.com',
        fullName: 'A',
        marker: null,
        universityId: '',
        departmentId: null,
      );
      s = c.read(createAccountViewModelProvider());
      expect(s.errorMessage, 'Something went wrong. Reference: abc');
    });

    test('a Course Director is sent with its department', () async {
      final repo = FakeAdminRepository();
      final c = _container(repo);
      final created = await _create(c).submit(
        email: 'cd@example.com',
        fullName: 'Dana Director',
        marker: AccountMarker.courseDirector,
        universityId: '',
        departmentId: 'd1',
      );
      expect(created, isNotNull);
      expect(repo.created.single.marker, AccountMarker.courseDirector);
      expect(repo.created.single.departmentId, 'd1');
    });

    test('a Course Director without a department is refused, never sent, '
        'and the error shows under the department', () async {
      final repo = FakeAdminRepository();
      final c = _container(repo);
      final vm = _create(c);
      for (final id in [null, '', '  ']) {
        expect(
          await vm.submit(
            email: 'cd@example.com',
            fullName: 'Dana',
            marker: AccountMarker.courseDirector,
            universityId: '',
            departmentId: id,
          ),
          isNull,
        );
        final s = c.read(createAccountViewModelProvider());
        expect(s.departmentError, AdminStrings.departmentRequiredForDirector);
        expect(s.submitting, isFalse);
      }
      expect(repo.created, isEmpty);
    });

    test('validate gives early feedback without sending', () async {
      final repo = FakeAdminRepository();
      final c = _container(repo);
      final vm = _create(c);
      expect(vm.needsDepartment(AccountMarker.courseDirector), isTrue);
      expect(vm.needsDepartment(AccountMarker.lecturer), isFalse);
      expect(vm.needsDepartment(null), isFalse);
      expect(
        vm.validate(
          email: 'cd@example.com',
          fullName: 'Dana',
          marker: AccountMarker.courseDirector,
          universityId: '',
          departmentId: null,
        ),
        isFalse,
      );
      expect(
        vm.validate(
          email: 'cd@example.com',
          fullName: 'Dana',
          marker: AccountMarker.courseDirector,
          universityId: '',
          departmentId: 'd1',
        ),
        isTrue,
      );
      expect(repo.created, isEmpty);
    });

    test('the department is optional for the other markers', () async {
      final repo = FakeAdminRepository();
      final c = _container(repo);
      final vm = _create(c);
      for (final marker in [
        null,
        AccountMarker.student,
        AccountMarker.ta,
        AccountMarker.lecturer,
      ]) {
        expect(
          await vm.submit(
            email: 'a@example.com',
            fullName: 'A',
            marker: marker,
            universityId: '',
            departmentId: null,
          ),
          isNotNull,
        );
      }
      expect(repo.created.map((i) => i.departmentId), everyElement(isNull));
    });

    test('the Students Admin scope never sends a Course Director', () async {
      final repo = FakeAdminRepository();
      final c = _container(repo);
      c.listen(
        createAccountViewModelProvider(scope: AccountsScope.students),
        (_, _) {},
      );
      final vm = c.read(
        createAccountViewModelProvider(scope: AccountsScope.students).notifier,
      );
      expect(vm.needsDepartment(AccountMarker.courseDirector), isFalse);
      // The scope has its own repository provider: it is not the admin fake,
      // so only the state is checked here. Validation does not ask for a
      // department.
      expect(
        vm.validate(
          email: 'a@example.com',
          fullName: 'A',
          marker: AccountMarker.courseDirector,
          universityId: '',
          departmentId: null,
        ),
        isTrue,
      );
    });

    test('the Course Director error codes map to fixed messages', () async {
      final repo = FakeAdminRepository();
      final c = _container(repo);
      final vm = _create(c);
      Future<CreateAccountState> run(ValidationFailure failure) async {
        repo.createFailure = failure;
        await vm.submit(
          email: 'cd@example.com',
          fullName: 'Dana',
          marker: AccountMarker.courseDirector,
          universityId: '',
          departmentId: 'd1',
        );
        return c.read(createAccountViewModelProvider());
      }

      var s = await run(
        const ValidationFailure({
          'departmentId': ['Server words'],
        }, code: 'department.required'),
      );
      expect(s.departmentError, AdminStrings.departmentRequiredForDirector);
      expect(s.errorMessage, isNull);
      s = await run(
        const ValidationFailure({
          'departmentId': ['Server words'],
        }, code: 'department.not_found'),
      );
      expect(s.departmentError, AdminStrings.departmentNotFound);
      expect(s.errorMessage, isNull);
    });

    test('bad values are refused before any request', () async {
      final repo = FakeAdminRepository();
      final c = _container(repo);
      final vm = _create(c);
      expect(
        await vm.submit(
          email: 'nope',
          fullName: '  ',
          marker: null,
          universityId: 'a b',
          departmentId: null,
        ),
        isNull,
      );
      final s = c.read(createAccountViewModelProvider());
      expect(s.emailError, isNotNull);
      expect(s.fullNameError, isNotNull);
      expect(s.universityIdError, isNotNull);
      expect(repo.created, isEmpty);
    });

    test('a second submit while one runs is ignored', () async {
      final gate = Completer<void>();
      final repo = FakeAdminRepository()..gate = gate.future;
      final c = _container(repo);
      final vm = _create(c);
      Future<Object?> go() => vm.submit(
        email: 'a@example.com',
        fullName: 'A',
        marker: null,
        universityId: '',
        departmentId: null,
      );
      final first = go();
      await Future<void>.delayed(Duration.zero);
      expect(c.read(createAccountViewModelProvider()).submitting, isTrue);
      expect(await go(), isNull);
      gate.complete();
      expect(await first, isNotNull);
      expect(repo.created, hasLength(1));
    });

    test('editing a field clears its server error', () async {
      final repo = FakeAdminRepository()
        ..createFailure = const ConflictFailure(code: 'user.email_taken');
      final c = _container(repo);
      final vm = _create(c);
      await vm.submit(
        email: 'a@example.com',
        fullName: 'A',
        marker: null,
        universityId: '',
        departmentId: null,
      );
      vm.clearFieldError('fullName');
      expect(c.read(createAccountViewModelProvider()).emailError, isNotNull);
      vm.clearFieldError('email');
      expect(c.read(createAccountViewModelProvider()).emailError, isNull);
    });
  });

  group('UserAccountViewModel: deactivate and activate', () {
    test('sends only {isActive} and reloads the user and the list', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')]);
      final c = _container(repo);
      c.listen(userDetailViewModelProvider('u1'), (_, _) {});
      c.listen(usersListViewModelProvider(), (_, _) {});
      await c.read(userDetailViewModelProvider('u1').future);
      await c.read(usersListViewModelProvider().future);
      final vm = _account(c, 'u1');
      await vm.setActive(false);
      expect(repo.updates.single.$1, 'u1');
      expect(repo.updates.single.$2.isActive, isFalse);
      expect(repo.updates.single.$2.fullName, isNull);
      expect(
        c.read(userAccountViewModelProvider('u1')).notice,
        'Account deactivated.',
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        (await c.read(userDetailViewModelProvider('u1').future)).isActive,
        isFalse,
      );
      await vm.setActive(true);
      expect(
        c.read(userAccountViewModelProvider('u1')).notice,
        'Account activated.',
      );
    });

    test('the last active System Admin 409 shows a fixed message', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')])
        ..updateFailure = const ConflictFailure(code: 'user.last_system_admin');
      final c = _container(repo);
      await c
          .read(userAccountViewModelProvider('u1').notifier)
          .setActive(false);
      final s = c.read(userAccountViewModelProvider('u1'));
      expect(s.errorMessage, AdminStrings.lastAdminDeactivate);
      expect(s.notice, isNull);
      expect(s.busy, isFalse);
    });

    test('a second action while one runs is ignored', () async {
      final gate = Completer<void>();
      final repo = FakeAdminRepository(users: [adminUser('u1')])
        ..gate = gate.future;
      final c = _container(repo);
      final vm = _account(c, 'u1');
      final first = vm.setActive(false);
      await Future<void>.delayed(Duration.zero);
      await vm.setActive(false);
      await vm.forceLogout();
      gate.complete();
      await first;
      expect(repo.updates, hasLength(1));
      expect(repo.logouts, isEmpty);
    });

    test('a change to your own account loads the session again', () async {
      final session = FakeSessionController(
        SessionSignedIn(makeUser(id: 'ME', global: const {Role.systemAdmin})),
      );
      final repo = FakeAdminRepository(users: [adminUser('me')]);
      final c = _container(repo, session: session);
      await c
          .read(userAccountViewModelProvider('me').notifier)
          .assignRole(Role.studentsAdmin);
      expect(session.refreshes, 1);
      await c
          .read(userAccountViewModelProvider('other').notifier)
          .assignRole(Role.studentsAdmin);
      expect(session.refreshes, 1);
    });
  });

  group('UserAccountViewModel: privileged roles', () {
    test('only CourseDirector, Lecturer, StudentsAdmin and SystemAdmin are '
        'offered', () {
      final none = adminUser('u1');
      expect(none.assignableMissing, [
        Role.courseDirector,
        Role.lecturer,
        Role.studentsAdmin,
        Role.systemAdmin,
      ]);
      final some = adminUser(
        'u1',
        roles: [
          globalRole(Role.student),
          globalRole(Role.studentsAdmin),
          const UserRole(role: Role.courseDirector, global: false),
        ],
      );
      expect(some.privilegedGlobalRoles, [Role.studentsAdmin]);
      expect(some.assignableMissing, [
        Role.courseDirector,
        Role.lecturer,
        Role.systemAdmin,
      ]);
      expect(some.readOnlyRoles, hasLength(2));
    });

    test(
      'a Lecturer is assigned without a department and removed again',
      () async {
        final repo = FakeAdminRepository(users: [adminUser('u1')]);
        final c = _container(repo);
        final vm = _account(c, 'u1');
        expect(await vm.assignRole(Role.lecturer, departmentId: 'd1'), isTrue);
        expect(repo.assigned.single, ('u1', Role.lecturer));
        // A department is never sent with Lecturer.
        expect(repo.assignedDepartments.single, isNull);
        expect(
          c.read(userAccountViewModelProvider('u1')).notice,
          AdminStrings.roleAssigned,
        );
        await vm.revokeRole(Role.lecturer);
        expect(repo.revoked.single, ('u1', Role.lecturer));
        expect(
          c.read(userAccountViewModelProvider('u1')).notice,
          AdminStrings.roleRemoved,
        );
      },
    );

    test('a Course Director can also be given Lecturer', () async {
      final repo = FakeAdminRepository(
        users: [
          adminUser(
            'u1',
            departmentId: 'd1',
            roles: [globalRole(Role.courseDirector)],
          ),
        ],
      );
      final c = _container(repo);
      expect(await _account(c, 'u1').assignRole(Role.lecturer), isTrue);
      final user = repo.users.single;
      expect(user.privilegedGlobalRoles, [Role.courseDirector, Role.lecturer]);
    });

    test(
      'assign sends the role, revoke removes it, both with a notice',
      () async {
        final repo = FakeAdminRepository(users: [adminUser('u1')]);
        final c = _container(repo);
        final vm = _account(c, 'u1');
        await vm.assignRole(Role.courseDirector, departmentId: 'd1');
        expect(repo.assigned.single, ('u1', Role.courseDirector));
        expect(
          c.read(userAccountViewModelProvider('u1')).notice,
          'Role assigned.',
        );
        await vm.revokeRole(Role.courseDirector);
        expect(repo.revoked.single, ('u1', Role.courseDirector));
        expect(
          c.read(userAccountViewModelProvider('u1')).notice,
          'Role removed.',
        );
      },
    );

    test('a CourseDirector is sent with its department', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')]);
      final c = _container(repo);
      final ok = await _account(
        c,
        'u1',
      ).assignRole(Role.courseDirector, departmentId: 'd2');
      expect(ok, isTrue);
      expect(repo.assigned.single, ('u1', Role.courseDirector));
      expect(repo.assignedDepartments.single, 'd2');
    });

    test(
      'a CourseDirector without a department is refused, never sent',
      () async {
        final repo = FakeAdminRepository(users: [adminUser('u1')]);
        final c = _container(repo);
        final vm = _account(c, 'u1');
        for (final id in [null, '', '  ']) {
          expect(
            await vm.assignRole(Role.courseDirector, departmentId: id),
            false,
          );
          final state = c.read(userAccountViewModelProvider('u1'));
          expect(state.departmentError, AdminStrings.departmentRequired);
          expect(state.busy, isFalse);
        }
        expect(repo.assigned, isEmpty);
      },
    );

    test('StudentsAdmin and SystemAdmin drop a department', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')]);
      final c = _container(repo);
      final vm = _account(c, 'u1');
      await vm.assignRole(Role.studentsAdmin, departmentId: 'd1');
      await vm.assignRole(Role.systemAdmin, departmentId: 'd1');
      expect(repo.assignedDepartments, [null, null]);
    });

    test('a 400 on departmentId shows under the department field', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')]);
      final c = _container(repo);
      final vm = _account(c, 'u1');
      String? field() =>
          c.read(userAccountViewModelProvider('u1')).departmentError;
      String? general() =>
          c.read(userAccountViewModelProvider('u1')).errorMessage;
      repo.assignFailure = const ValidationFailure(
        {},
        code: 'department.not_found',
      );
      expect(
        await vm.assignRole(Role.courseDirector, departmentId: 'x'),
        false,
      );
      expect(field(), AdminStrings.departmentNotFound);
      expect(general(), isNull);
      repo.assignFailure = const ValidationFailure({
        'departmentId': ['Pick one.'],
      });
      await vm.assignRole(Role.courseDirector, departmentId: 'x');
      expect(field(), 'Pick one.');
      expect(general(), isNull);
      vm.clearDepartmentError();
      expect(field(), isNull);
    });

    test('an enrolled student is a 409 with a fixed message', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')])
        ..assignFailure = const ConflictFailure(
          code: 'course_director.enrolled_student',
        );
      final c = _container(repo);
      final ok = await _account(
        c,
        'u1',
      ).assignRole(Role.courseDirector, departmentId: 'd1');
      expect(ok, isFalse);
      final state = c.read(userAccountViewModelProvider('u1'));
      expect(state.errorMessage, AdminStrings.courseDirectorEnrolledStudent);
      expect(state.departmentError, isNull);
    });

    test('Student and TA are refused and never sent', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')]);
      final c = _container(repo);
      final vm = _account(c, 'u1');
      for (final role in [Role.student, Role.ta]) {
        await vm.assignRole(role);
        expect(
          c.read(userAccountViewModelProvider('u1')).errorMessage,
          AdminStrings.roleNotAssignable,
        );
        await vm.revokeRole(role);
      }
      expect(repo.assigned, isEmpty);
      expect(repo.revoked, isEmpty);
    });

    test(
      'already held, deactivated and unknown 409s have fixed messages',
      () async {
        final repo = FakeAdminRepository(users: [adminUser('u1')]);
        final c = _container(repo);
        final vm = _account(c, 'u1');
        String? message() =>
            c.read(userAccountViewModelProvider('u1')).errorMessage;
        repo.assignFailure = const ConflictFailure(
          code: 'role.already_assigned',
        );
        await vm.assignRole(Role.systemAdmin);
        expect(message(), AdminStrings.roleAlreadyAssigned);
        repo.assignFailure = const ConflictFailure(code: 'user.inactive');
        await vm.assignRole(Role.systemAdmin);
        expect(message(), codeMessages['user.inactive']);
        repo.assignFailure = const ConflictFailure();
        await vm.assignRole(Role.systemAdmin);
        expect(message(), AdminStrings.roleAssignConflict);
        repo.assignFailure = const NotFoundFailure(code: 'role.not_found');
        await vm.assignRole(Role.systemAdmin);
        expect(message(), AdminStrings.roleNotFound);
        repo.assignFailure = const NotFoundFailure(code: 'user.not_found');
        await vm.assignRole(Role.systemAdmin);
        expect(message(), notFoundMessage);
        repo.assignFailure = const ValidationFailure(
          {},
          code: 'role.not_assignable',
        );
        await vm.assignRole(Role.systemAdmin);
        expect(message(), AdminStrings.roleNotAssignable);
      },
    );

    test('a role that is not held is a 404 with a fixed message', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')])
        ..revokeFailure = const NotFoundFailure(code: 'role.not_assigned');
      final c = _container(repo);
      await c
          .read(userAccountViewModelProvider('u1').notifier)
          .revokeRole(Role.studentsAdmin);
      expect(
        c.read(userAccountViewModelProvider('u1')).errorMessage,
        AdminStrings.roleNotHeld,
      );
    });

    test('removing the last System Admin: own and other wording', () async {
      final repo = FakeAdminRepository(
        users: [adminUser('me'), adminUser('u1')],
      )..revokeFailure = const ConflictFailure(code: 'role.last_system_admin');
      final c = _container(repo);
      await c
          .read(userAccountViewModelProvider('me').notifier)
          .revokeRole(Role.systemAdmin);
      expect(
        c.read(userAccountViewModelProvider('me')).errorMessage,
        AdminStrings.lastAdminRemoveSelf,
      );
      await c
          .read(userAccountViewModelProvider('u1').notifier)
          .revokeRole(Role.systemAdmin);
      expect(
        c.read(userAccountViewModelProvider('u1')).errorMessage,
        AdminStrings.lastAdminRemove,
      );
    });
  });

  group('UserAccountViewModel: delete account', () {
    test(
      'deletes the user, gives a notice and builds the list again',
      () async {
        final repo = FakeAdminRepository(
          users: [adminUser('u1'), adminUser('u2')],
        );
        final c = _container(repo);
        c.listen(usersListViewModelProvider(), (_, _) {});
        await c.read(usersListViewModelProvider().future);
        final vm = _account(c, 'u1');
        expect(await vm.deleteAccount(), isTrue);
        expect(repo.deleted, ['u1']);
        final state = c.read(userAccountViewModelProvider('u1'));
        expect(state.notice, AdminStrings.accountDeleted);
        expect(state.errorMessage, isNull);
        expect(state.busy, isFalse);
        final list = await c.read(usersListViewModelProvider().future);
        expect(list.items.map((u) => u.id), ['u2']);
      },
    );

    test('your own account is refused without a request', () async {
      final repo = FakeAdminRepository(users: [adminUser('me')]);
      final c = _container(repo);
      expect(await _account(c, 'ME').deleteAccount(), isFalse);
      expect(repo.deleted, isEmpty);
      expect(
        c.read(userAccountViewModelProvider('ME')).errorMessage,
        codeMessages['user.delete_self'],
      );
    });

    test('the Students Admin scope is refused without a request', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')]);
      final c = _container(repo);
      final provider = userAccountViewModelProvider(
        'u1',
        scope: AccountsScope.students,
      );
      c.listen(provider, (_, _) {});
      expect(await c.read(provider.notifier).deleteAccount(), isFalse);
      expect(repo.deleted, isEmpty);
      expect(c.read(provider).errorMessage, forbiddenMessage);
    });

    test('a second action while one runs is ignored', () async {
      final gate = Completer<void>();
      final repo = FakeAdminRepository(users: [adminUser('u1')])
        ..gate = gate.future;
      final c = _container(repo);
      final vm = _account(c, 'u1');
      final first = vm.deleteAccount();
      await Future<void>.delayed(Duration.zero);
      expect(await vm.deleteAccount(), isFalse);
      gate.complete();
      expect(await first, isTrue);
      expect(repo.deleted, ['u1']);
    });

    test('the four server answers have fixed messages', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')]);
      final c = _container(repo);
      final vm = _account(c, 'u1');
      String? message() =>
          c.read(userAccountViewModelProvider('u1')).errorMessage;
      for (final (failure, text) in [
        (
          const NotFoundFailure(code: 'user.not_found'),
          AdminStrings.userNotFound,
        ),
        (
          const ConflictFailure(code: 'user.delete_self'),
          codeMessages['user.delete_self']!,
        ),
        (
          const ConflictFailure(code: 'role.last_system_admin'),
          AdminStrings.lastAdminDelete,
        ),
        (
          const ConflictFailure(code: 'user.directs_active_offerings'),
          AdminStrings.deleteDirectsOfferings,
        ),
      ]) {
        repo.deleteFailure = failure;
        expect(await vm.deleteAccount(), isFalse);
        expect(message(), text, reason: '$failure');
        expect(c.read(userAccountViewModelProvider('u1')).notice, isNull);
      }
    });
  });

  group('UserAccountViewModel: reset temporary password', () {
    test(
      'returns the password only as the result and keeps it out of state',
      () async {
        final repo = FakeAdminRepository(users: [adminUser('u1')]);
        final c = _container(repo);
        c.listen(userDetailViewModelProvider('u1'), (_, _) {});
        c.listen(usersListViewModelProvider(), (_, _) {});
        final issued = await c
            .read(userAccountViewModelProvider('u1').notifier)
            .resetPassword();
        expect(issued!.value, secretPassword);
        expect(repo.resets, ['u1']);
        await Future<void>.delayed(Duration.zero);
        _expectNoSecret(c, 'u1');
      },
    );

    test('your own account is refused without a request', () async {
      final repo = FakeAdminRepository(users: [adminUser('me')]);
      final c = _container(repo);
      final issued = await c
          .read(userAccountViewModelProvider('me').notifier)
          .resetPassword();
      expect(issued, isNull);
      expect(repo.resets, isEmpty);
      expect(
        c.read(userAccountViewModelProvider('me')).errorMessage,
        codeMessages['user.self_reset'],
      );
    });

    test('the server 409s still have messages', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')])
        ..resetFailure = const ConflictFailure(code: 'user.inactive');
      final c = _container(repo);
      final vm = _account(c, 'u1');
      expect(await vm.resetPassword(), isNull);
      expect(
        c.read(userAccountViewModelProvider('u1')).errorMessage,
        codeMessages['user.inactive'],
      );
      repo.resetFailure = const ConflictFailure(code: 'user.self_reset');
      expect(await vm.resetPassword(), isNull);
      expect(
        c.read(userAccountViewModelProvider('u1')).errorMessage,
        codeMessages['user.self_reset'],
      );
    });
  });

  group('UserAccountViewModel: force logout', () {
    test('the notice has the count, singular and plural', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')]);
      final c = _container(repo);
      final vm = _account(c, 'u1');
      String? notice() => c.read(userAccountViewModelProvider('u1')).notice;
      repo.revokedCount = 3;
      await vm.forceLogout();
      expect(notice(), '3 sessions ended.');
      repo.revokedCount = 1;
      await vm.forceLogout();
      expect(notice(), '1 session ended.');
      repo.revokedCount = 0;
      await vm.forceLogout();
      expect(notice(), '0 sessions ended.');
      expect(repo.logouts, ['u1', 'u1', 'u1']);
    });

    test('a 404 shows the not-found message and reloads', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')])
        ..logoutFailure = const NotFoundFailure();
      final c = _container(repo);
      await _account(c, 'u1').forceLogout();
      expect(
        c.read(userAccountViewModelProvider('u1')).errorMessage,
        notFoundMessage,
      );
    });
  });

  group('UserProfileViewModel', () {
    test('sends only the changed keys', () async {
      final repo = FakeAdminRepository(
        users: [adminUser('u1', departmentId: 'd1')],
      );
      final c = _container(repo);
      final user = adminUser('u1', departmentId: 'd1');
      final vm = _profile(c, 'u1');
      expect(
        await vm.save(
          user,
          fullName: ' New Name ',
          universityId: 'U1001',
          departmentId: 'd1',
        ),
        isTrue,
      );
      final patch = repo.updates.single.$2;
      expect(patch.fullName, 'New Name');
      expect(patch.universityId, isNull);
      expect(patch.departmentId, isNull);
      expect(patch.isActive, isNull);
      expect(
        await vm.save(
          user,
          fullName: user.fullName,
          universityId: 'U2',
          departmentId: 'd2',
        ),
        isTrue,
      );
      final second = repo.updates.last.$2;
      expect(second.fullName, isNull);
      expect(second.universityId, 'U2');
      expect(second.departmentId, 'd2');
    });

    test('nothing changed sends nothing', () async {
      final repo = FakeAdminRepository();
      final c = _container(repo);
      final user = adminUser('u1');
      expect(
        await c
            .read(userProfileViewModelProvider('u1').notifier)
            .save(
              user,
              fullName: user.fullName,
              universityId: user.universityId!,
              departmentId: null,
            ),
        isFalse,
      );
      expect(
        c.read(userProfileViewModelProvider('u1')).errorMessage,
        AdminStrings.noChanges,
      );
      expect(repo.updates, isEmpty);
    });

    test('bad values and a cleared university id are refused', () async {
      final repo = FakeAdminRepository();
      final c = _container(repo);
      final vm = _profile(c, 'u1');
      await vm.save(
        adminUser('u1'),
        fullName: '',
        universityId: '',
        departmentId: null,
      );
      var s = c.read(userProfileViewModelProvider('u1'));
      expect(s.fullNameError, isNotNull);
      expect(s.universityIdError, AdminStrings.universityIdCannotClear);
      await vm.save(
        adminUser('u1', universityId: null),
        fullName: 'Ok',
        universityId: 'bad id!',
        departmentId: null,
      );
      s = c.read(userProfileViewModelProvider('u1'));
      expect(s.universityIdError, AdminStrings.universityIdChars);
      expect(repo.updates, isEmpty);
    });

    test(
      'a taken university id goes under its field and editing clears it',
      () async {
        final repo = FakeAdminRepository()
          ..updateFailure = const ConflictFailure(
            code: 'user.university_id_taken',
          );
        final c = _container(repo);
        final vm = _profile(c, 'u1');
        await vm.save(
          adminUser('u1'),
          fullName: 'X',
          universityId: 'U9',
          departmentId: null,
        );
        expect(
          c.read(userProfileViewModelProvider('u1')).universityIdError,
          AdminStrings.universityIdTaken,
        );
        vm.clearFieldError('universityId');
        expect(
          c.read(userProfileViewModelProvider('u1')).universityIdError,
          isNull,
        );
      },
    );
  });

  group('UsersListViewModel and search', () {
    test('pages of 20, and the search starts again at page 1', () async {
      final repo = FakeAdminRepository(
        users: [
          for (var i = 0; i < 25; i++)
            adminUser('u$i', email: 'user$i@x', name: i == 3 ? 'Zed' : 'N$i'),
        ],
      );
      final c = _container(repo);
      c.listen(usersListViewModelProvider(), (_, _) {});
      expect(
        (await c.read(usersListViewModelProvider().future)).items,
        hasLength(20),
      );
      await c.read(usersListViewModelProvider().notifier).goToPage(2);
      expect(
        c.read(usersListViewModelProvider()).requireValue.items,
        hasLength(5),
      );
      c.read(usersSearchViewModelProvider().notifier).setText('  zed ');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final searched = await c.read(usersListViewModelProvider().future);
      expect(searched.items.single.fullName, 'Zed');
      expect(repo.listCalls.last.query, 'zed');
      expect(repo.listCalls.last.page, 1);
    });

    test(
      'a text that is too long or has a control character is not sent',
      () async {
        final repo = FakeAdminRepository();
        final c = _container(repo);
        c.listen(usersListViewModelProvider(), (_, _) {});
        await c.read(usersListViewModelProvider().future);
        final before = repo.listCalls.length;
        final search = c.read(usersSearchViewModelProvider().notifier);
        search.setText('a' * 101);
        expect(
          c.read(usersSearchViewModelProvider()).error,
          AdminStrings.searchTooLong,
        );
        search.setText('a\u0000');
        expect(
          c.read(usersSearchViewModelProvider()).error,
          AdminStrings.searchControlChars,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(repo.listCalls.length, before);
        search.setText('ok');
        expect(c.read(usersSearchViewModelProvider()).error, isNull);
      },
    );

    test('a failure is kept as the error of the state', () async {
      final repo = FakeAdminRepository()
        ..listFailure = const ForbiddenFailure();
      final c = _container(repo);
      c.listen(usersListViewModelProvider(), (_, _) {});
      await expectLater(
        c.read(usersListViewModelProvider().future),
        throwsA(const ForbiddenFailure()),
      );
    });
  });

  group('UserDetailViewModel', () {
    test('finds the user, or NotFound', () async {
      final repo = FakeAdminRepository(users: [adminUser('u1')]);
      final c = _container(repo);
      final found = userDetailViewModelProvider('u1');
      c.listen(found, (_, _) {});
      expect((await c.read(found.future)).id, 'u1');
      final missing = userDetailViewModelProvider('zz');
      c.listen(missing, (_, _) {});
      await expectLater(
        c.read(missing.future),
        throwsA(const NotFoundFailure()),
      );
    });
  });

  group('global announcements (System Admin)', () {
    test(
      'create posts exactly the trimmed title and body, then reloads',
      () async {
        final a = FakeGlobalAnnouncements([announcement('a0')]);
        final c = _container(FakeAdminRepository(), announcements: a);
        c.listen(globalAnnouncementsViewModelProvider, (_, _) {});
        await c.read(globalAnnouncementsViewModelProvider.future);
        final vm = _form(c);
        await vm.submit(title: ' Hello ', body: ' World ');
        expect(a.posted.single, ('Hello', 'World'));
        expect(
          c.read(globalAnnouncementFormViewModelProvider).created,
          isNotNull,
        );
        await Future<void>.delayed(Duration.zero);
        final list = await c.read(globalAnnouncementsViewModelProvider.future);
        expect(list.items.first.title, 'Hello');
      },
    );

    test('empty and too long values are refused, server errors go under '
        'their fields', () async {
      final a = FakeGlobalAnnouncements();
      final c = _container(FakeAdminRepository(), announcements: a);
      final vm = _form(c);
      await vm.submit(title: '', body: 'x' * 10001);
      var s = c.read(globalAnnouncementFormViewModelProvider);
      expect(s.titleError, isNotNull);
      expect(s.bodyError, isNotNull);
      expect(a.posted, isEmpty);
      a.createFailure = const ValidationFailure({
        'title': ['too long'],
      });
      await vm.submit(title: 'T', body: 'B');
      s = c.read(globalAnnouncementFormViewModelProvider);
      expect(s.titleError, 'too long');
      vm.clearFieldError('title');
      expect(
        c.read(globalAnnouncementFormViewModelProvider).titleError,
        isNull,
      );
    });

    test('a second post while one runs is ignored', () async {
      final a = FakeGlobalAnnouncements()..gate = Completer<void>();
      final c = _container(FakeAdminRepository(), announcements: a);
      final vm = _form(c);
      final first = vm.submit(title: 'T', body: 'B');
      await Future<void>.delayed(Duration.zero);
      await vm.submit(title: 'T', body: 'B');
      a.gate!.complete();
      await first;
      expect(a.posted, hasLength(1));
    });

    test('delete removes the item; a 404 gives the fixed message', () async {
      final a = FakeGlobalAnnouncements([
        announcement('a0'),
        announcement('a1'),
      ]);
      final c = _container(FakeAdminRepository(), announcements: a);
      c.listen(globalAnnouncementsViewModelProvider, (_, _) {});
      await c.read(globalAnnouncementsViewModelProvider.future);
      final vm = _delete(c);
      await vm.delete('a0');
      expect(a.deleted, ['a0']);
      await Future<void>.delayed(Duration.zero);
      expect(
        (await c.read(
          globalAnnouncementsViewModelProvider.future,
        )).items.single.id,
        'a1',
      );
      a.deleteFailure = const NotFoundFailure();
      await vm.delete('a1');
      expect(
        c.read(deleteGlobalAnnouncementViewModelProvider).errorMessage,
        notFoundMessage,
      );
    });
  });
}
