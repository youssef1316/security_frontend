import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/one_time_secret_dialog.dart';
import '../../admin_strings.dart';
import '../../domain/admin_rules.dart';
import '../../domain/entities/issued_password.dart';
import '../../domain/entities/new_account_input.dart';
import '../viewmodels/create_account_view_model.dart';
import 'department_dropdown.dart';

/// Opens the "Create account" dialog. On `201` the form closes and the
/// temporary password is shown at once in the one-time dialog (the password
/// travels only as the result of the form dialog and as the argument of that
/// call: it is in no provider and no field).
Future<void> showCreateAccountDialog(BuildContext context) async {
  final created = await showDialog<CreatedAccount>(
    context: context,
    builder: (context) => const CreateAccountDialog(),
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
  )?.showSnackBar(const SnackBar(content: Text(AdminStrings.accountCreated)));
}

/// Email, full name, an optional role (Student, TA or Lecturer), an optional
/// university ID and an optional department. Create is disabled while the
/// request runs.
class CreateAccountDialog extends ConsumerStatefulWidget {
  const CreateAccountDialog({super.key});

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
    final notifier = ref.read(createAccountViewModelProvider.notifier);
    final created = await notifier.submit(
      email: _email.text,
      fullName: _name.text,
      marker: _marker,
      universityId: _universityId.text,
      departmentId: _departmentId,
    );
    if (created == null || !mounted) return;
    // Close the form and hand the result (with the password) to the caller.
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createAccountViewModelProvider);
    final notifier = ref.read(createAccountViewModelProvider.notifier);
    final busy = state.submitting;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text(AdminStrings.createAccount),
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
                            setState(() => _marker = value);
                          },
                  ),
                  const SizedBox(height: 16),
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
                  const SizedBox(height: 8),
                  DepartmentDropdown(
                    value: _departmentId,
                    enabled: !busy,
                    errorText: state.departmentError,
                    onChanged: (id) {
                      notifier.clearFieldError('department');
                      setState(() => _departmentId = id);
                    },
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
