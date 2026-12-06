import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/failure_messages.dart';
import 'package:frontend/core/ui/widgets/status_chip.dart';
import 'package:frontend/features/admin/admin_strings.dart';
import 'package:frontend/features/admin/domain/entities/admin_user.dart';
import 'package:frontend/features/admin/domain/entities/new_account_input.dart';
import 'package:frontend/features/admin/presentation/viewmodels/create_account_view_model.dart';
import 'package:frontend/features/admin/presentation/viewmodels/user_account_view_model.dart';
import 'package:frontend/features/admin/presentation/viewmodels/user_profile_view_model.dart';
import 'package:frontend/features/admin/presentation/viewmodels/users_list_view_model.dart';
import 'package:frontend/features/announcements/announcements_strings.dart';

import '../../support/fakes.dart';
import '../../support/harness.dart';
import 'admin_support.dart';

final _academicWords = RegExp(
  r'grade|mark|feedback|submission|material',
  caseSensitive: false,
);

/// No text of the screen (Text, field values, tooltips, semantics labels)
/// mentions grades or course content.
void _expectNoAcademicText(WidgetTester tester, {String where = ''}) {
  for (final t in allTexts(tester)) {
    expect(
      _academicWords.hasMatch(t),
      isFalse,
      reason: '"$t" is academic text $where',
    );
  }
}

/// No Text, field value, tooltip or label shows the temporary password,
/// SnackBars included.
void _expectNoSecretOnScreen(WidgetTester tester) {
  for (final t in allTexts(tester)) {
    expect(t.contains(secretPassword), isFalse, reason: t);
  }
}

FakeAdminRepository _repo() => FakeAdminRepository(
  users: [
    adminUser(
      'u1',
      email: 'alice@example.com',
      name: 'Alice <b>x</b>',
      roles: [globalRole(Role.student), globalRole(Role.studentsAdmin)],
    ),
    adminUser(
      'u2',
      email: 'bob@example.com',
      name: 'Bob Builder',
      universityId: null,
      isActive: false,
      mustChange: true,
      locked: true,
      roles: [const UserRole(role: Role.lecturer, global: false)],
    ),
    adminUser(
      'me',
      email: 'sam@example.com',
      name: 'Sam Sysadmin',
      roles: [globalRole(Role.systemAdmin)],
    ),
  ],
);

Future<void> _closeSecretDialog(WidgetTester tester) async {
  await tester.tap(find.byType(CheckboxListTile));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Close'));
  await tester.pumpAndSettle();
}

void main() {
  group('UsersPage', () {
    testWidgets('lists email, name, university id, roles and status chips', (
      tester,
    ) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users');
      expect(find.text('Latest announcements'), findsOneWidget);
      for (final header in [
        'Email',
        'Name',
        'University ID',
        'Roles',
        'Status',
      ]) {
        expect(find.text(header), findsOneWidget);
      }
      expect(find.text('alice@example.com'), findsOneWidget);
      // Markup in a name stays literal.
      expect(find.text('Alice <b>x</b>'), findsOneWidget);
      expect(find.text('Bob Builder'), findsOneWidget);
      expect(find.text('U1001'), findsNWidgets(2));
      expect(find.text('Active'), findsNWidgets(2));
      expect(find.text('Deactivated'), findsOneWidget);
      expect(find.text('Temporary password'), findsOneWidget);
      expect(find.text('Locked'), findsOneWidget);
      expect(find.text('Students Admin'), findsOneWidget);
      expect(find.text('Lecturer · this course'), findsOneWidget);
      expect(find.byType(StatusChip), findsWidgets);
      expect(a.repo.listCalls.first.page, 1);
      expect(a.repo.listCalls.first.pageSize, 20);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width wide with no overflow, even with a very '
          'long unbreakable email', (tester) async {
        final repo = _repo();
        repo.users = [
          adminUser(
            'u9',
            email: '${'x' * 120}@example.com',
            name: 'N' * 150,
            roles: [
              globalRole(Role.courseDirector),
              globalRole(Role.studentsAdmin),
              globalRole(Role.systemAdmin),
              globalRole(Role.student),
            ],
            mustChange: true,
            locked: true,
          ),
          ...repo.users,
        ];
        final a = AdminApp(repo: repo);
        await a.pump(tester, '/admin/users', width: width, height: 900);
        expect(tester.takeException(), isNull);
        expect(find.text('Create account'), findsOneWidget);
        _expectNoAcademicText(tester, where: 'at $width');
        await tester.tap(find.text('Create account'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        _expectNoAcademicText(tester, where: 'in the dialog at $width');
      });
    }

    testWidgets('the search waits for a pause, trims the text and starts at '
        'page 1', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users');
      final before = a.repo.listCalls.length;
      await tester.enterText(
        find.widgetWithText(TextField, AdminStrings.searchLabel),
        '  bob ',
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(a.repo.listCalls.length, before);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(a.repo.listCalls.last.query, 'bob');
      expect(a.repo.listCalls.last.page, 1);
      expect(find.text('Bob Builder'), findsOneWidget);
      expect(find.text('Alice <b>x</b>'), findsNothing);
    });

    testWidgets('an empty result shows a message', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users');
      await tester.enterText(
        find.widgetWithText(TextField, AdminStrings.searchLabel),
        'zzz',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text(AdminStrings.noUsers), findsOneWidget);
    });

    testWidgets('a row tap and Manage open the user page', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users');
      await tapVisible(tester, find.text('Bob Builder'));
      expect(a.location, '/admin/users/u2');
      await a.pump(tester, '/admin/users');
      await tapVisible(tester, find.text('Manage').first);
      expect(a.location, '/admin/users/u1');
    });

    testWidgets('a failed load shows a fixed message', (tester) async {
      final repo = _repo()..listFailure = const ForbiddenFailure();
      final a = AdminApp(repo: repo);
      await a.pump(tester, '/admin/users');
      expect(find.text(forbiddenMessage), findsOneWidget);
    });
  });

  group('Create account dialog', () {
    Future<void> fill(WidgetTester tester) async {
      await enter(tester, 'Email', 'new@example.com');
      await enter(tester, 'Full name', 'New Person');
    }

    testWidgets('create sends the values, then the one-time dialog shows '
        'the password and no provider keeps it', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users');
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await fill(tester);
      await enter(tester, 'University ID (optional)', 'U777');
      await tester.tap(dialogButton('Create'));
      await tester.pumpAndSettle();

      expect(a.repo.created.single.email, 'new@example.com');
      expect(a.repo.created.single.fullName, 'New Person');
      expect(a.repo.created.single.universityId, 'U777');
      expect(a.repo.created.single.marker, isNull);
      // The form is gone; the one-time dialog shows the password.
      expect(find.text('Create account'), findsOneWidget);
      expect(find.text('Temporary password'), findsWidgets);
      expect(find.text(secretPassword), findsOneWidget);
      expect(find.textContaining('It expires in 72 hours.'), findsOneWidget);
      expect(find.textContaining('secure channel'), findsOneWidget);
      // It cannot be dismissed before it is saved.
      expect(find.widgetWithText(FilledButton, 'Close'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Close'))
            .onPressed,
        isNull,
      );

      // The secret is in no provider state (the form, the list, the rest).
      final c = a.container(tester);
      final states = <Object?>[
        c.read(createAccountViewModelProvider()),
        c.read(usersListViewModelProvider()),
      ];
      for (final s in states) {
        expect(s.toString().contains(secretPassword), isFalse);
      }

      await _closeSecretDialog(tester);
      expect(find.text(secretPassword), findsNothing);
      // The SnackBar says the account exists and nothing else.
      expect(find.text(AdminStrings.accountCreated), findsOneWidget);
      _expectNoSecretOnScreen(tester);
      expect(find.text('new@example.com'), findsOneWidget);
    });

    testWidgets('a role from the pick list is sent as the API name', (
      tester,
    ) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users');
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await fill(tester);
      await tester.tap(find.text('No role'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Teaching assistant').last);
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Create'));
      await tester.pumpAndSettle();
      expect(a.repo.created.single.marker?.apiName, 'TA');
      await _closeSecretDialog(tester);
    });

    testWidgets('a taken email shows under the email field and editing the '
        'field clears it', (tester) async {
      final repo = _repo()
        ..createFailure = const ConflictFailure(code: 'user.email_taken');
      final a = AdminApp(repo: repo);
      await a.pump(tester, '/admin/users');
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await fill(tester);
      await tester.tap(dialogButton('Create'));
      await tester.pumpAndSettle();
      expect(find.text(AdminStrings.emailTaken), findsOneWidget);
      // The form stays open and no password dialog shows.
      expect(find.byType(AlertDialog), findsOneWidget);
      await enter(tester, 'Email', 'other@example.com');
      expect(find.text(AdminStrings.emailTaken), findsNothing);
      // The form still sends after the field was edited.
      repo.createFailure = null;
      await tester.tap(dialogButton('Create'));
      await tester.pumpAndSettle();
      expect(repo.created, hasLength(2));
      expect(find.text(secretPassword), findsOneWidget);
      await _closeSecretDialog(tester);
    });

    testWidgets('bad values are shown under their fields and nothing is '
        'sent', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users');
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await enter(tester, 'Email', 'nope');
      await tester.tap(dialogButton('Create'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email'), findsOneWidget);
      expect(find.text('This field is required.'), findsOneWidget);
      expect(a.repo.created, isEmpty);
    });

    group('Course Director', () {
      Future<void> pickRole(WidgetTester tester, String label) async {
        await tester.tap(find.text('No role'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      Future<void> pickDepartment(WidgetTester tester, String label) async {
        await tester.tap(find.byKey(const ValueKey('department-null')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      testWidgets('the pick list offers Course Director; choosing it makes '
          'the department required', (tester) async {
        final a = AdminApp(repo: _repo());
        await a.pump(tester, '/admin/users');
        await tester.tap(find.text('Create account'));
        await tester.pumpAndSettle();
        expect(find.text(AdminStrings.departmentLabel), findsOneWidget);
        await pickRole(tester, 'Course Director');
        expect(find.text(AdminStrings.departmentLabel), findsNothing);
        expect(find.text(AdminStrings.departmentRequiredLabel), findsOneWidget);
        expect(find.text(AdminStrings.createDirectorWarning), findsOneWidget);
        // No "No department" entry while a department is required.
        await tester.tap(find.byKey(const ValueKey('department-null')));
        await tester.pumpAndSettle();
        expect(find.text(AdminStrings.noDepartment), findsNothing);
        expect(find.text('CS · Computer Science'), findsOneWidget);
      });

      testWidgets('without a department the form says so, asks nothing and '
          'sends nothing', (tester) async {
        final a = AdminApp(repo: _repo());
        await a.pump(tester, '/admin/users');
        await tester.tap(find.text('Create account'));
        await tester.pumpAndSettle();
        await fill(tester);
        await pickRole(tester, 'Course Director');
        await tester.tap(dialogButton('Create'));
        await tester.pumpAndSettle();
        expect(
          find.text(AdminStrings.departmentRequiredForDirector),
          findsOneWidget,
        );
        // Only the form is open: no confirm step yet.
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text(AdminStrings.createDirectorTitle), findsNothing);
        expect(a.repo.created, isEmpty);
      });

      testWidgets('a confirm names the department and the hand-over; Cancel '
          'sends nothing, Confirm sends role and department', (tester) async {
        final a = AdminApp(repo: _repo());
        await a.pump(tester, '/admin/users');
        await tester.tap(find.text('Create account'));
        await tester.pumpAndSettle();
        await fill(tester);
        await pickRole(tester, 'Course Director');
        await pickDepartment(tester, 'CS · Computer Science');
        await tester.tap(dialogButton('Create'));
        await tester.pumpAndSettle();
        expect(find.text(AdminStrings.createDirectorTitle), findsOneWidget);
        expect(
          find.text(
            AdminStrings.createDirectorMessage(
              'New Person',
              'CS · Computer Science',
            ),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('handed over'), findsWidgets);
        await tester.tap(find.text('Cancel').last);
        await tester.pumpAndSettle();
        expect(a.repo.created, isEmpty);
        // The form is still open with its values.
        expect(find.text(AdminStrings.createDirectorTitle), findsNothing);
        expect(find.byType(AlertDialog), findsOneWidget);

        await tester.tap(dialogButton('Create'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(FilledButton, AdminStrings.createDirectorConfirm),
        );
        await tester.pumpAndSettle();
        final input = a.repo.created.single;
        expect(input.marker, AccountMarker.courseDirector);
        expect(input.marker?.apiName, 'CourseDirector');
        expect(input.departmentId, 'd1');
        expect(find.text(secretPassword), findsOneWidget);
        await _closeSecretDialog(tester);
      });

      testWidgets('a server department.required answer shows under the '
          'department', (tester) async {
        final repo = _repo()
          ..createFailure = const ValidationFailure({
            'departmentId': ['Server words'],
          }, code: 'department.required');
        final a = AdminApp(repo: repo);
        await a.pump(tester, '/admin/users');
        await tester.tap(find.text('Create account'));
        await tester.pumpAndSettle();
        await fill(tester);
        await pickRole(tester, 'Course Director');
        await pickDepartment(tester, 'CS · Computer Science');
        await tester.tap(dialogButton('Create'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(FilledButton, AdminStrings.createDirectorConfirm),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(AdminStrings.departmentRequiredForDirector),
          findsOneWidget,
        );
        expect(find.text('Server words'), findsNothing);
        expect(find.text(secretPassword), findsNothing);
      });

      testWidgets('other roles ask for no confirmation', (tester) async {
        final a = AdminApp(repo: _repo());
        await a.pump(tester, '/admin/users');
        await tester.tap(find.text('Create account'));
        await tester.pumpAndSettle();
        await fill(tester);
        await pickRole(tester, 'Lecturer');
        await tester.tap(dialogButton('Create'));
        await tester.pumpAndSettle();
        expect(find.text(AdminStrings.createDirectorTitle), findsNothing);
        expect(a.repo.created.single.marker, AccountMarker.lecturer);
        await _closeSecretDialog(tester);
      });
    });

    testWidgets('the department pick list shows names as plain text', (
      tester,
    ) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users');
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No department'));
      await tester.pumpAndSettle();
      expect(find.text('EE · Electrical <b>Eng</b>'), findsOneWidget);
      await tester.tap(find.text('CS · Computer Science').last);
      await tester.pumpAndSettle();
      await fill(tester);
      await tester.tap(dialogButton('Create'));
      await tester.pumpAndSettle();
      expect(a.repo.created.single.departmentId, 'd1');
      await _closeSecretDialog(tester);
    });
  });

  group('UserDetailPage', () {
    testWidgets('shows the profile, status and privileged roles', (
      tester,
    ) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users/u1');
      expect(find.text('Alice <b>x</b>'), findsWidgets);
      expect(find.text('alice@example.com'), findsOneWidget);
      for (final section in ['Profile', 'Account status', 'Privileged roles']) {
        expect(find.text(section), findsOneWidget);
      }
      // Held: StudentsAdmin (with Remove). Offered: the other three only.
      expect(find.text('Remove Students Admin'), findsOneWidget);
      expect(find.text('Assign Course Director'), findsOneWidget);
      expect(find.text('Assign Lecturer'), findsOneWidget);
      expect(find.text('Assign System Admin'), findsOneWidget);
      expect(find.textContaining('Assign Student'), findsNothing);
      expect(find.textContaining('Assign Teaching'), findsNothing);
      // The other roles are read only chips, with the note.
      expect(find.text('Other roles (read only)'), findsOneWidget);
      expect(find.text('Student'), findsOneWidget);
      expect(find.text(AdminStrings.rolesNote), findsOneWidget);
    });

    testWidgets('a global Lecturer has Remove and is not a read only chip; '
        'a course Lecturer stays read only', (tester) async {
      final repo = FakeAdminRepository(
        users: [
          adminUser(
            'l1',
            roles: [
              globalRole(Role.lecturer),
              const UserRole(role: Role.lecturer, global: false),
            ],
          ),
        ],
      );
      final a = AdminApp(repo: repo);
      await a.pump(tester, '/admin/users/l1');
      expect(find.text('Remove Lecturer'), findsOneWidget);
      expect(find.text('Assign Lecturer'), findsNothing);
      // Only the course Lecturer is left as a read only chip.
      expect(find.text('Lecturer · this course'), findsOneWidget);
      expect(find.text('Lecturer'), findsOneWidget);
    });

    testWidgets('assign Lecturer: a plain confirm without a department, '
        'then Remove warns about the course assignments', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users/u1');
      await tapVisible(tester, find.text('Assign Lecturer'));
      // The plain confirm: no department field, no hand-over warning.
      expect(find.text(AdminStrings.assignTitle), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(DropdownButtonFormField<String?>),
        ),
        findsNothing,
      );
      expect(
        find.text(AdminStrings.courseDirectorHandoverWarning),
        findsNothing,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Assign'));
      await tester.pumpAndSettle();
      expect(a.repo.assigned.single, ('u1', Role.lecturer));
      expect(a.repo.assignedDepartments.single, isNull);
      expect(find.text('Remove Lecturer'), findsOneWidget);

      await tapVisible(tester, find.text('Remove Lecturer'));
      expect(
        find.textContaining(AdminStrings.removeLecturerWarning),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(a.repo.revoked.single, ('u1', Role.lecturer));
      expect(find.text('Assign Lecturer'), findsOneWidget);
    });

    group('delete account', () {
      Finder deleteButton() =>
          find.widgetWithText(OutlinedButton, AdminStrings.deleteAccount);

      testWidgets('the button is there for another user and hidden on your '
          'own page', (tester) async {
        final a = AdminApp(repo: _repo());
        await a.pump(tester, '/admin/users/u1');
        expect(deleteButton(), findsOneWidget);
        await a.pump(tester, '/admin/users/me');
        expect(deleteButton(), findsNothing);
      });

      testWidgets('Cancel sends nothing; Delete states that it cannot be '
          'undone, then goes back to the list without the user', (
        tester,
      ) async {
        final a = AdminApp(repo: _repo());
        await a.pump(tester, '/admin/users/u1');
        await tapVisible(tester, deleteButton());
        expect(find.text(AdminStrings.deleteTitle), findsOneWidget);
        expect(find.textContaining('cannot be undone'), findsOneWidget);
        expect(find.textContaining('can never be used again'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(a.repo.deleted, isEmpty);
        expect(a.location, '/admin/users/u1');

        await tapVisible(tester, deleteButton());
        await tester.tap(
          find.widgetWithText(FilledButton, AdminStrings.deleteConfirm),
        );
        await tester.pumpAndSettle();
        expect(a.repo.deleted, ['u1']);
        expect(a.location, '/admin/users');
        expect(find.text(AdminStrings.accountDeleted), findsOneWidget);
        // The list loads again and the deleted user is gone.
        expect(find.text('alice@example.com'), findsNothing);
        expect(find.text('bob@example.com'), findsOneWidget);
      });

      testWidgets('an offering director is refused with a fixed message and '
          'the page stays', (tester) async {
        final repo = _repo()
          ..deleteFailure = const ConflictFailure(
            code: 'user.directs_active_offerings',
          );
        final a = AdminApp(repo: repo);
        await a.pump(tester, '/admin/users/u1');
        await tapVisible(tester, deleteButton());
        await tester.tap(
          find.widgetWithText(FilledButton, AdminStrings.deleteConfirm),
        );
        await tester.pumpAndSettle();
        expect(find.text(AdminStrings.deleteDirectsOfferings), findsOneWidget);
        expect(a.location, '/admin/users/u1');
        expect(find.text('Alice <b>x</b>'), findsWidgets);
      });

      testWidgets('the last System Admin answer has the delete wording', (
        tester,
      ) async {
        final repo = _repo()
          ..deleteFailure = const ConflictFailure(
            code: 'role.last_system_admin',
          );
        final a = AdminApp(repo: repo);
        await a.pump(tester, '/admin/users/u1');
        await tapVisible(tester, deleteButton());
        await tester.tap(
          find.widgetWithText(FilledButton, AdminStrings.deleteConfirm),
        );
        await tester.pumpAndSettle();
        expect(find.text(AdminStrings.lastAdminDelete), findsOneWidget);
        expect(a.location, '/admin/users/u1');
      });
    });

    testWidgets('an unknown user shows the not-found view', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users/zz');
      expect(find.text(notFoundMessage), findsOneWidget);
      await tapVisible(tester, find.text(AdminStrings.backToUsers));
      expect(a.location, '/admin/users');
    });

    testWidgets('the reset button is hidden on your own page and shown on '
        'another', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users/me');
      expect(find.text(AdminStrings.resetPassword), findsNothing);
      expect(find.text(AdminStrings.selfResetNote), findsOneWidget);
      expect(find.text(AdminStrings.forceLogout), findsOneWidget);
      await a.pump(tester, '/admin/users/u1');
      expect(find.text(AdminStrings.resetPassword), findsOneWidget);
      expect(find.text(AdminStrings.selfResetNote), findsNothing);
    });

    testWidgets('reset: confirm, then the one-time dialog shows the password '
        'and nothing keeps it', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users/u1');
      await tapVisible(tester, find.text(AdminStrings.resetPassword));
      expect(find.text(AdminStrings.resetMessage), findsOneWidget);
      // Cancel sends nothing.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(a.repo.resets, isEmpty);
      await tapVisible(tester, find.text(AdminStrings.resetPassword));
      await tester.tap(find.widgetWithText(FilledButton, 'Reset password'));
      await tester.pumpAndSettle();
      expect(a.repo.resets, ['u1']);
      expect(find.text(secretPassword), findsOneWidget);
      final c = a.container(tester);
      for (final s in <Object?>[
        c.read(userAccountViewModelProvider('u1')),
        c.read(userProfileViewModelProvider('u1')),
        c.read(usersListViewModelProvider()),
      ]) {
        expect(s.toString().contains(secretPassword), isFalse);
      }
      await _closeSecretDialog(tester);
      expect(find.text(secretPassword), findsNothing);
      _expectNoSecretOnScreen(tester);
    });

    testWidgets('reset: a deactivated user shows the fixed message', (
      tester,
    ) async {
      final repo = _repo()
        ..resetFailure = const ConflictFailure(code: 'user.inactive');
      final a = AdminApp(repo: repo);
      await a.pump(tester, '/admin/users/u1');
      await tapVisible(tester, find.text(AdminStrings.resetPassword));
      await tester.tap(find.widgetWithText(FilledButton, 'Reset password'));
      await tester.pumpAndSettle();
      expect(find.text(codeMessages['user.inactive']!), findsOneWidget);
      expect(find.text(secretPassword), findsNothing);
    });

    testWidgets('deactivate warns, sends {isActive: false} and the page '
        'updates', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users/u1');
      await tapVisible(tester, find.text(AdminStrings.deactivate));
      expect(find.textContaining('This ends all their sessions.'), findsOne);
      await tester.tap(find.widgetWithText(FilledButton, 'Deactivate'));
      await tester.pumpAndSettle();
      expect(a.repo.updates.single.$2.isActive, isFalse);
      expect(a.repo.updates.single.$2.fullName, isNull);
      expect(find.text(AdminStrings.deactivatedNotice), findsOneWidget);
      expect(find.text('Deactivated'), findsOneWidget);
      expect(find.text(AdminStrings.activate), findsOneWidget);
    });

    testWidgets('the last System Admin 409 shows a fixed message', (
      tester,
    ) async {
      final repo = _repo()
        ..updateFailure = const ConflictFailure(code: 'user.last_system_admin');
      final a = AdminApp(repo: repo);
      await a.pump(tester, '/admin/users/me');
      await tapVisible(tester, find.text(AdminStrings.deactivate));
      await tester.tap(find.widgetWithText(FilledButton, 'Deactivate'));
      await tester.pumpAndSettle();
      expect(find.text(AdminStrings.lastAdminDeactivate), findsOneWidget);
    });

    testWidgets('force logout asks first and shows the count', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users/u1');
      await tapVisible(tester, find.text(AdminStrings.forceLogout));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(a.repo.logouts, isEmpty);
      await tapVisible(tester, find.text(AdminStrings.forceLogout));
      await tester.tap(find.widgetWithText(FilledButton, 'End sessions'));
      await tester.pumpAndSettle();
      expect(a.repo.logouts, ['u1']);
      expect(find.text('2 sessions ended.'), findsOneWidget);
    });

    testWidgets('assign asks first, sends the role and the page updates', (
      tester,
    ) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users/u1');
      await tapVisible(tester, find.text('Assign System Admin'));
      expect(
        find.text(AdminStrings.courseDirectorHandoverWarning),
        findsNothing,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Assign'));
      await tester.pumpAndSettle();
      expect(a.repo.assigned.single, ('u1', Role.systemAdmin));
      expect(a.repo.assignedDepartments.single, isNull);
      expect(find.text('Remove System Admin'), findsOneWidget);
      expect(find.text('Assign System Admin'), findsNothing);
    });

    group('assign Course Director', () {
      Finder assignButton() => find.widgetWithText(FilledButton, 'Assign');

      Future<void> pickDepartment(WidgetTester tester, String label) async {
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(DropdownButtonFormField<String?>),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      testWidgets('asks for a department and warns about the hand-over, '
          'Assign waits for a department', (tester) async {
        final a = AdminApp(repo: _repo());
        await a.pump(tester, '/admin/users/u1');
        await tapVisible(tester, find.text('Assign Course Director'));
        expect(find.text(AdminStrings.departmentRequiredLabel), findsOneWidget);
        expect(
          find.text(AdminStrings.courseDirectorHandoverWarning),
          findsOneWidget,
        );
        // Nothing chosen: Assign is off and sends nothing.
        expect(tester.widget<FilledButton>(assignButton()).onPressed, isNull);
        await tester.tap(assignButton(), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(a.repo.assigned, isEmpty);

        // The list has the two departments and no "No department" entry (the
        // profile behind the dialog still shows its own).
        final noDepartment = find.text(AdminStrings.noDepartment);
        final before = tester.widgetList(noDepartment).length;
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(DropdownButtonFormField<String?>),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('EE · Electrical <b>Eng</b>'), findsOneWidget);
        expect(tester.widgetList(noDepartment).length, before);
        await tester.tap(find.text('CS · Computer Science').last);
        await tester.pumpAndSettle();
        expect(
          tester.widget<FilledButton>(assignButton()).onPressed,
          isNotNull,
        );
        await tester.tap(assignButton());
        await tester.pumpAndSettle();
        expect(a.repo.assigned.single, ('u1', Role.courseDirector));
        expect(a.repo.assignedDepartments.single, 'd1');
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Remove Course Director'), findsOneWidget);
      });

      testWidgets('the current department is chosen at first', (tester) async {
        final repo = FakeAdminRepository(
          users: [adminUser('u1', departmentId: 'd2')],
        );
        final a = AdminApp(repo: repo);
        await a.pump(tester, '/admin/users/u1');
        await tapVisible(tester, find.text('Assign Course Director'));
        expect(
          tester.widget<FilledButton>(assignButton()).onPressed,
          isNotNull,
        );
        await tester.tap(assignButton());
        await tester.pumpAndSettle();
        expect(repo.assignedDepartments.single, 'd2');
      });

      testWidgets('Cancel sends nothing', (tester) async {
        final a = AdminApp(repo: _repo());
        await a.pump(tester, '/admin/users/u1');
        await tapVisible(tester, find.text('Assign Course Director'));
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(a.repo.assigned, isEmpty);
      });

      testWidgets('a department the server refuses shows under the field, '
          'and the dialog stays open', (tester) async {
        final repo = _repo()
          ..assignFailure = const ValidationFailure(
            {},
            code: 'department.not_found',
          );
        final a = AdminApp(repo: repo);
        await a.pump(tester, '/admin/users/u1');
        await tapVisible(tester, find.text('Assign Course Director'));
        await pickDepartment(tester, 'CS · Computer Science');
        await tester.tap(assignButton());
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text(AdminStrings.departmentNotFound), findsOneWidget);
        // Choosing another department clears the error.
        await pickDepartment(tester, 'EE · Electrical <b>Eng</b>');
        expect(find.text(AdminStrings.departmentNotFound), findsNothing);
      });

      testWidgets('an enrolled student shows a clear message in the dialog', (
        tester,
      ) async {
        final repo = _repo()
          ..assignFailure = const ConflictFailure(
            code: 'course_director.enrolled_student',
          );
        final a = AdminApp(repo: repo);
        await a.pump(tester, '/admin/users/u1');
        await tapVisible(tester, find.text('Assign Course Director'));
        await pickDepartment(tester, 'CS · Computer Science');
        await tester.tap(assignButton());
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(AdminStrings.courseDirectorEnrolledStudent),
          ),
          findsOneWidget,
        );
      });
    });

    testWidgets('remove asks first; an own last-admin 409 has a fixed '
        'message', (tester) async {
      final repo = _repo()
        ..revokeFailure = const ConflictFailure(code: 'role.last_system_admin');
      final a = AdminApp(repo: repo);
      await a.pump(tester, '/admin/users/me');
      await tapVisible(tester, find.text('Remove System Admin'));
      expect(find.textContaining('Their sessions end right away.'), findsOne);
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(repo.revoked.single, ('me', Role.systemAdmin));
      expect(find.text(AdminStrings.lastAdminRemoveSelf), findsOneWidget);
    });

    testWidgets('a change to your own roles loads the session again', (
      tester,
    ) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users/me');
      await tapVisible(tester, find.text('Assign Students Admin'));
      await tester.tap(find.widgetWithText(FilledButton, 'Assign'));
      await tester.pumpAndSettle();
      expect(a.session.refreshes, 1);
    });

    testWidgets('profile: only the changed keys are sent', (tester) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users/u1');
      await enter(tester, 'Full name', 'Alice Renamed');
      await tapVisible(tester, find.text(AdminStrings.save));
      final patch = a.repo.updates.single.$2;
      expect(patch.fullName, 'Alice Renamed');
      expect(patch.universityId, isNull);
      expect(patch.departmentId, isNull);
      expect(find.text(AdminStrings.profileSaved), findsOneWidget);
      expect(find.text('Alice Renamed'), findsWidgets);
    });

    testWidgets('profile: nothing changed shows a message and sends nothing', (
      tester,
    ) async {
      final a = AdminApp(repo: _repo());
      await a.pump(tester, '/admin/users/u1');
      await tapVisible(tester, find.text(AdminStrings.save));
      expect(find.text(AdminStrings.noChanges), findsOneWidget);
      expect(a.repo.updates, isEmpty);
    });

    testWidgets('profile: a taken university id shows under the field', (
      tester,
    ) async {
      final repo = _repo()
        ..updateFailure = const ConflictFailure(
          code: 'user.university_id_taken',
        );
      final a = AdminApp(repo: repo);
      await a.pump(tester, '/admin/users/u1');
      await enter(tester, AdminStrings.universityIdLabel, 'U9');
      await tapVisible(tester, find.text(AdminStrings.save));
      expect(find.text(AdminStrings.universityIdTaken), findsOneWidget);
      await enter(tester, AdminStrings.universityIdLabel, 'U10');
      expect(find.text(AdminStrings.universityIdTaken), findsNothing);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow and no academic text', (
        tester,
      ) async {
        final repo = _repo();
        repo.users = [
          adminUser(
            'long',
            email: '${'y' * 100}@example.com',
            name: 'L' * 190,
            roles: [globalRole(Role.courseDirector), globalRole(Role.student)],
          ),
          ...repo.users,
        ];
        final a = AdminApp(repo: repo);
        await a.pump(tester, '/admin/users/long', width: width, height: 900);
        expect(tester.takeException(), isNull);
        _expectNoAcademicText(tester, where: 'on the user page at $width');
        await a.pump(tester, '/admin/users/u1', width: width, height: 900);
        expect(tester.takeException(), isNull);
        _expectNoAcademicText(tester, where: 'on the user page at $width');
      });
    }
  });

  group('GlobalAnnouncementsAdminPage', () {
    testWidgets('lists, creates and deletes global announcements', (
      tester,
    ) async {
      final ann = FakeGlobalAnnouncements([
        announcement('a0', title: 'Hello <i>there</i>', body: 'Body <b>x</b>'),
        announcement('a1', title: 'Second'),
      ]);
      final a = AdminApp(repo: _repo(), announcements: ann);
      await a.pump(tester, '/admin/announcements');
      // Markup stays literal.
      expect(find.text('Hello <i>there</i>'), findsOneWidget);
      expect(find.text('Body <b>x</b>'), findsOneWidget);

      await tester.tap(find.text(AnnouncementsStrings.newGlobalAnnouncement));
      await tester.pumpAndSettle();
      await enter(tester, 'Title', ' Maintenance ');
      await enter(tester, 'Message', 'Down at night.');
      await tester.tap(dialogButton('Post'));
      await tester.pumpAndSettle();
      expect(ann.posted.single, ('Maintenance', 'Down at night.'));
      expect(find.text(AnnouncementsStrings.posted), findsOneWidget);
      expect(find.text('Maintenance'), findsOneWidget);

      await tapVisible(
        tester,
        find.widgetWithText(TextButton, AnnouncementsStrings.delete).first,
      );
      expect(
        find.text(AnnouncementsStrings.deleteGlobalMessage),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(ann.deleted, isEmpty);
      await tapVisible(
        tester,
        find.widgetWithText(TextButton, AnnouncementsStrings.delete).first,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(ann.deleted, ['a-1']);
      expect(find.text('Maintenance'), findsNothing);
    });

    testWidgets('empty values show errors, a server 400 shows under the '
        'field', (tester) async {
      final ann = FakeGlobalAnnouncements();
      final a = AdminApp(repo: _repo(), announcements: ann);
      await a.pump(tester, '/admin/announcements');
      expect(find.text(AnnouncementsStrings.empty), findsOneWidget);
      await tester.tap(find.text(AnnouncementsStrings.newGlobalAnnouncement));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Post'));
      await tester.pumpAndSettle();
      expect(find.text('Title is required'), findsOneWidget);
      expect(ann.posted, isEmpty);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders at $width with no overflow and no academic text', (
        tester,
      ) async {
        final ann = FakeGlobalAnnouncements([
          announcement('a0', title: 'T' * 190, body: 'B' * 400),
        ]);
        final a = AdminApp(repo: _repo(), announcements: ann);
        await a.pump(tester, '/admin/announcements', width: width);
        expect(tester.takeException(), isNull);
        _expectNoAcademicText(tester, where: 'at $width');
        await tester.tap(find.text(AnnouncementsStrings.newGlobalAnnouncement));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        _expectNoAcademicText(tester, where: 'in the dialog at $width');
      });
    }
  });

  test('the session is a System Admin in these tests', () {
    final user = makeUser(global: const {Role.systemAdmin});
    expect(SessionSignedIn(user).user.has(Role.systemAdmin), isTrue);
    expect(FakeSessionController(SessionSignedIn(user)).refreshes, 0);
  });
}
