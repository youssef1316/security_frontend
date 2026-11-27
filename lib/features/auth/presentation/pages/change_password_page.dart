import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/session_controller.dart';
import '../../../../core/auth/session_state.dart';
import '../../../../core/routing/role_guard.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/password_field.dart';
import '../../../../core/ui/widgets/responsive_form.dart';
import '../../../../core/validation/validators.dart';
import '../../auth_strings.dart';
import '../viewmodels/change_password_view_model.dart';

/// `/change-password`. Forced while the password is temporary (FD2): no menu
/// then, only "Sign out". Otherwise a normal change with a link from the
/// account page.
class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  late final bool _forced;

  @override
  void initState() {
    super.initState();
    final session = ref.read(sessionControllerProvider);
    _forced = session is SessionSignedIn && session.user.mustChangePassword;
  }

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (ref.read(changePasswordViewModelProvider).submitting) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    ref
        .read(changePasswordViewModelProvider.notifier)
        .submit(currentPassword: _current.text, newPassword: _new.text);
  }

  void _onDone(bool wasForced) {
    _current.clear();
    _new.clear();
    _confirm.clear();
    if (wasForced) {
      final session = ref.read(sessionControllerProvider);
      context.go(
        session is SessionSignedIn ? landingFor(session.user) : Routes.home,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AuthStrings.passwordChanged)),
      );
      context.go(Routes.account);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(changePasswordViewModelProvider);
    ref.listen(changePasswordViewModelProvider.select((s) => s.done), (
      previous,
      done,
    ) {
      if (done) {
        _onDone(ref.read(changePasswordViewModelProvider).wasForced);
      }
    });
    return RoleScaffold(
      title: AuthStrings.changePasswordTitle,
      body: ResponsiveForm(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Form(
            key: _form,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _forced
                        ? AuthStrings.forcedPasswordText
                        : AuthStrings.normalPasswordText,
                  ),
                  const SizedBox(height: 16),
                  _PasswordField(
                    controller: _current,
                    label: _forced ? 'Temporary password' : 'Current password',
                    hint: AutofillHints.password,
                    error: state.fieldErrors?['currentPassword']?.first,
                    validator: (v) =>
                        Validators.required(v, 'Current password'),
                  ),
                  const SizedBox(height: 16),
                  _PasswordField(
                    controller: _new,
                    label: 'New password',
                    hint: AutofillHints.newPassword,
                    error: state.fieldErrors?['newPassword']?.first,
                    validator: (v) =>
                        Validators.newPassword(v) ??
                        (v == _current.text ? AuthStrings.sameAsCurrent : null),
                  ),
                  const SizedBox(height: 16),
                  _PasswordField(
                    controller: _confirm,
                    label: 'Confirm new password',
                    hint: AutofillHints.newPassword,
                    validator: (v) =>
                        v == _new.text ? null : AuthStrings.confirmMismatch,
                    onSubmitted: _submit,
                  ),
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    ErrorText(state.errorMessage!),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: state.submitting ? null : _submit,
                    child: Text(
                      state.submitting ? 'Saving…' : 'Change password',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.validator,
    this.error,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final String? error;
  final String? Function(String?) validator;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return PasswordField(
      controller: controller,
      label: label,
      autofillHint: hint,
      errorText: error,
      validator: validator,
      textInputAction: onSubmitted == null
          ? TextInputAction.next
          : TextInputAction.done,
      onSubmitted: onSubmitted,
    );
  }
}
