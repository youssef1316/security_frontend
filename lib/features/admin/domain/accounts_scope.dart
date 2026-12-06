/// Which accounts a user-management screen works on. The System Admin sees
/// every account; the Students Admin sees STUDENT accounts only (backend D101,
/// `/api/students-admin/students/accounts`). Everything else about the screens
/// (list, create, edit, deactivate, temporary password, force logout) is the
/// same code, switched by this value.
enum AccountsScope {
  admin,
  students;

  /// The System Admin hands out the privileged roles. The Students Admin has no
  /// role routes at all.
  bool get canManageRoles => this == admin;

  /// The System Admin may give a new account a role (Student, TA, Lecturer or
  /// Course Director). A new account of the Students Admin is always a
  /// Student: the request has no role field.
  bool get canChooseMarker => this == admin;

  /// Only the System Admin deletes accounts (`DELETE /api/admin/users/{id}`).
  bool get canDeleteAccounts => this == admin;

  /// `GET /api/departments` is open to the Course Director and the System
  /// Admin only, so the Students Admin form has no department picker.
  bool get hasDepartmentList => this == admin;

  /// The access report belongs to the System Admin.
  bool get hasAccessReport => this == admin;
}
