import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/confirm_dialog.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/one_time_secret_dialog.dart';
import '../../../director/presentation/viewmodels/departments_view_model.dart';
import '../../../students_admin/students_admin_strings.dart';
import '../../admin_strings.dart';
import '../../domain/accounts_scope.dart';
import '../../domain/admin_rules.dart';
import '../../domain/entities/issued_password.dart';
import '../../domain/entities/new_account_input.dart';
import '../accounts_scope_ui.dart';
import '../viewmodels/create_account_view_model.dart';
import 'department_dropdown.dart';

/// Opens the "Create account" dialog. On `201` the form closes and the
/// temporary password is shown at once in the one-time dialog (the password
/// travels only as the result of the form dialog and as the argument of that
/// call: it is in no provider and no field).
Future<void> showCreateAccountDialog(
  BuildContext context, {
  AccountsScope scope = AccountsScope.admin,
}) async {
  final created = await showDialog<CreatedAccount>(
    context: context,
    builder: (context) => CreateAccountDialog(scope: scope),
  );
  if (created == null || !context.mounted) return;
  await showOneTimeSecretDialog(
    context,
    title: AdminStrings.temporaryPasswordTitle,
    secret: created.password.value,
    explanation: AdminStrings.temporaryPasswordExplanation,
    expiresAt: created.password.expiresAt,
  );
  if (!context.mounted) return;
  ScaffoldMessenger.maybeOf(
    context,
  )?.showSnackBar(SnackBar(content: Text(scope.createdNotice)));
}

/// Email, full name, an optional role (Student, TA, Lecturer or Course
/// Director), an optional university ID and a department. The department is
/// required for a Course Director: Create then asks for a confirmation, because
/// the department's active offerings are handed over to the new director.
/// Create is disabled while the request runs.
class CreateAccountDialog extends ConsumerStatefulWidget {
  const CreateAccountDialog({super.key, this.scope = AccountsScope.admin});

  /// The Students Admin's form has no role picker (the account is always a
  /// Student) and no department picker (the department list is not open to
  /// them).
  final AccountsScope scope;

  @override
  ConsumerState<CreateAccountDialog> createState() =>
      _CreateAccountDialogState();
}

class _CreateAccountDialogState extends ConsumerState<CreateAccountDialog> {
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _universityId = TextEditingController();
  AccountMarker? _marker;
  String? _departmentId;

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _universityId.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final notifier = ref.read(
      createAccountViewModelProvider(scope: widget.scope).notifier,
    );
    final marker = widget.scope.canChooseMarker ? _marker : null;
    if (notifier.needsDepartment(marker)) {
      // Check first, so the admin is not asked to confirm a form that cannot
      // be sent. Then warn about the hand-over.
      final valid = notifier.validate(
        email: _email.text,
        fullName: _name.text,
        marker: marker,
        universityId: _universityId.text,
        departmentId: _departmentId,
      );
      if (!valid || !mounted) return;
      final confirmed = await showConfirmDialog(
        context,
        title: AdminStrings.createDirectorTitle,
        message: AdminStrings.createDirectorMessage(
          _name.text.trim(),
          _departmentName(),
        ),
        confirmLabel: AdminStrings.createDirectorConfirm,
        destructive: true,
      );
      if (!confirmed || !mounted) return;
    }
    final created = await notifier.submit(
      email: _email.text,
      fullName: _name.text,
      marker: marker,
      universityId: _universityId.text,
      departmentId: _departmentId,
    );
    if (created == null || !mounted) return;
    // Close the form and hand the result (with the password) to the caller.
    Navigator.of(context).pop(created);
  }

  /// The chosen department as the picker shows it (server text: `Text` only).
  String _departmentName() {
    final list = ref.read(departmentsProvider).value ?? const [];
    for (final d in list) {
      if (d.id == _departmentId) return '${d.code} · ${d.name}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope;
    final directorChosen =
        scope.canChooseMarker && _marker == AccountMarker.courseDirector;
    final state = ref.watch(createAccountViewModelProvider(scope: scope));
    final notifier = ref.read(
      createAccountViewModelProvider(scope: scope).notifier,
    );
    final busy = state.submitting;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text(scope.createLabel),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: FocusTraversalGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _email,
                    enabled: !busy,
                    autofocus: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    keyboardType: TextInputType.emailAddress,
                    maxLength: emailMaxLength,
                    onChanged: (_) => notifier.clearFieldError('email'),
                    decoration: InputDecoration(
                      labelText: AdminStrings.emailLabel,
                      errorText: state.emailError,
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _name,
                    enabled: !busy,
                    maxLength: fullNameMaxLength,
                    onChanged: (_) => notifier.clearFieldError('fullName'),
                    decoration: InputDecoration(
                      labelText: AdminStrings.fullNameLabel,
                      errorText: state.fullNameError,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (scope.canChooseMarker)
                    DropdownButtonFormField<AccountMarker?>(
                      key: const ValueKey('role'),
                      initialValue: _marker,
                      isExpanded: true,
                      forceErrorText: state.roleError,
                      decoration: const InputDecoration(
                        labelText: AdminStrings.roleLabel,
                      ),
                      items: [
                        const DropdownMenuItem<AccountMarker?>(
                          child: Text(AdminStrings.noRole),
                        ),
                        for (final marker in AccountMarker.values)
                          DropdownMenuItem<AccountMarker?>(
                            value: marker,
                            child: Text(marker.label),
                          ),
                      ],
                      onChanged: busy
                          ? null
                          : (value) {
                              notifier.clearFieldError('role');
                              notifier.clearFieldError('department');
                              setState(() => _marker = value);
                            },
                    ),
                  if (scope.canChooseMarker)
                    const SizedBox(height: 16)
                  else ...[
                    Text(
                      StudentsAdminStrings.createdAsStudent,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    controller: _universityId,
                    enabled: !busy,
                    autocorrect: false,
                    enableSuggestions: false,
                    maxLength: universityIdMaxLength,
                    onChanged: (_) => notifier.clearFieldError('universityId'),
                    decoration: InputDecoration(
                      labelText: AdminStrings.universityIdLabel,
                      helperText: AdminStrings.universityIdHelp,
                      helperMaxLines: 2,
                      errorText: state.universityIdError,
                    ),
                  ),
                  if (scope.hasDepartmentList) ...[
                    const SizedBox(height: 8),
                    DepartmentDropdown(
                      value: _departmentId,
                      enabled: !busy,
                      // A Course Director needs a department.
                      allowNone: !directorChosen,
                      label: directorChosen
                          ? AdminStrings.departmentRequiredLabel
                          : AdminStrings.departmentLabel,
                      errorText: state.departmentError,
                      onChanged: (id) {
                        notifier.clearFieldError('department');
                        setState(() => _departmentId = id);
                      },
                    ),
                  ],
                  if (directorChosen) ...[
                    const SizedBox(height: 12),
                    Text(
                      AdminStrings.createDirectorWarning,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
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
            onPressed: busy ? null : () => Navigator.of(context).pop(),
            child: const Text(AdminStrings.cancel),
          ),
          FilledButton(
            onPressed: busy ? null : () => unawaited(_submit()),
            child: Text(busy ? AdminStrings.creating : AdminStrings.create),
          ),
        ],
      ),
    );
  }
}
