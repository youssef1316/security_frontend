import '../../../core/routing/routes.dart';
import '../../students_admin/students_admin_strings.dart';
import '../admin_strings.dart';
import '../domain/accounts_scope.dart';

/// The words and routes of the user screens for one [AccountsScope]. Every text
/// is fixed here; none comes from the server.
extension AccountsScopeUi on AccountsScope {
  String get listTitle => switch (this) {
    AccountsScope.admin => AdminStrings.usersTitle,
    AccountsScope.students => StudentsAdminStrings.accountsTitle,
  };

  String get createLabel => switch (this) {
    AccountsScope.admin => AdminStrings.createAccount,
    AccountsScope.students => StudentsAdminStrings.createAccount,
  };

  String get emptyText => switch (this) {
    AccountsScope.admin => AdminStrings.noUsers,
    AccountsScope.students => StudentsAdminStrings.noAccounts,
  };

  String get detailTitle => switch (this) {
    AccountsScope.admin => AdminStrings.userTitle,
    AccountsScope.students => StudentsAdminStrings.accountTitle,
  };

  String get backLabel => switch (this) {
    AccountsScope.admin => AdminStrings.backToUsers,
    AccountsScope.students => StudentsAdminStrings.backToAccounts,
  };

  String get createdNotice => switch (this) {
    AccountsScope.admin => AdminStrings.accountCreated,
    AccountsScope.students => StudentsAdminStrings.accountCreated,
  };

  /// The list page.
  String get listRoute => switch (this) {
    AccountsScope.admin => Routes.users,
    AccountsScope.students => Routes.studentAccounts,
  };

  /// The page of one account.
  String detailRoute(String id) => switch (this) {
    AccountsScope.admin => Routes.user(id),
    AccountsScope.students => Routes.studentAccount(id),
  };
}
