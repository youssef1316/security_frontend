import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../../director/presentation/viewmodels/departments_view_model.dart';
import '../../admin_strings.dart';
import '../../domain/accounts_scope.dart';
import '../../domain/entities/admin_user.dart';
import '../viewmodels/user_account_view_model.dart';
import 'department_dropdown.dart';

/// Opens the "assign Course Director" dialog for [user]: a required
/// department, a warning about the hand-over, and Assign. The dialog stays
/// open while the request runs and when the server refuses it (the error is
/// shown in it). The result of the assignment shows on the page.
Future<void> showAssignCourseDirectorDialog(
  BuildContext context, {
  required AdminUser user,
  AccountsScope scope = AccountsScope.admin,
}) => showDialog<void>(
  context: context,
  builder: (context) => AssignCourseDirectorDialog(user: user, scope: scope),
);

/// The department is required. The user's current department is chosen at
/// first. Assign stays disabled until a department of the list is chosen, and
/// while the request runs.
class AssignCourseDirectorDialog extends ConsumerStatefulWidget {
  const AssignCourseDirectorDialog({
    super.key,
    required this.user,
    this.scope = AccountsScope.admin,
  });

  final AdminUser user;
  final AccountsScope scope;

  @override
  ConsumerState<AssignCourseDirectorDialog> createState() =>
      _AssignCourseDirectorDialogState();
}

class _AssignCourseDirectorDialogState
    extends ConsumerState<AssignCourseDirectorDialog> {
  late String? _departmentId = widget.user.departmentId;

  UserAccountViewModel get _notifier => ref.read(
    userAccountViewModelProvider(widget.user.id, scope: widget.scope).notifier,
  );

  Future<void> _submit() async {
    final assigned = await _notifier.assignRole(
      Role.courseDirector,
      departmentId: _departmentId,
    );
    if (assigned && mounted) Navigator.of(context).pop();
  }

  void _cancel() {
    _notifier.clearDepartmentError();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(
      userAccountViewModelProvider(widget.user.id, scope: widget.scope),
    );
    final departments = ref.watch(departmentsProvider).value;
    final chosen =
        _departmentId != null &&
        (departments?.any((d) => d.id == _departmentId) ?? false);
    final busy = state.busy;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text(AdminStrings.assignTitle),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: FocusTraversalGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Server text: `Text` only.
                  Text(
                    AdminStrings.assignMessage(
                      widget.user.fullName,
                      Role.courseDirector.label,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DepartmentDropdown(
                    value: _departmentId,
                    allowNone: false,
                    enabled: !busy,
                    label: AdminStrings.departmentRequiredLabel,
                    errorText: state.departmentError,
                    onChanged: (id) {
                      _notifier.clearDepartmentError();
                      setState(() => _departmentId = id);
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AdminStrings.courseDirectorDepartmentNote,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AdminStrings.courseDirectorHandoverWarning,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    ErrorText(state.errorMessage!),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : _cancel,
            child: const Text(AdminStrings.cancel),
          ),
          FilledButton(
            onPressed: busy || !chosen ? null : () => unawaited(_submit()),
            child: const Text(AdminStrings.assign),
          ),
        ],
      ),
    );
  }
}
