import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/session_controller.dart';
import '../../../../core/auth/session_state.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/app_scaffold.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/password_field.dart';
import '../../../../core/ui/widgets/responsive_form.dart';
import '../../../../core/validation/validators.dart';
import '../../auth_strings.dart';
import '../viewmodels/login_view_model.dart';

/// `/login`. No "remember me". Password managers work (autofill hints).
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final state = ref.read(loginViewModelProvider);
    if (state.submitting || state.blocked) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    ref
        .read(loginViewModelProvider.notifier)
        .submit(email: _email.text, password: _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginViewModelProvider);
    final session = ref.watch(sessionControllerProvider);
    final notice = session is SessionSignedOut ? session.notice : null;
    final busy = state.submitting || state.blocked;
    return AppScaffold(
      title: AuthStrings.signInTitle,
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
                    'SecureLearn',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 24),
                  if (notice != null) ...[
                    _Notice(notice),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: _email,
                    decoration: InputDecoration(
                      labelText: 'Email',
                      errorText: state.fieldErrors?['email']?.first,
                    ),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    autocorrect: false,
                    inputFormatters: [LengthLimitingTextInputFormatter(256)],
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 16),
                  PasswordField(
                    controller: _password,
                    label: 'Password',
                    autofillHint: AutofillHints.password,
                    errorText: state.fieldErrors?['password']?.first,
                    validator: (v) => Validators.required(v, 'Password'),
                    onSubmitted: _submit,
                  ),
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    ErrorText(state.errorMessage!),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: busy ? null : _submit,
                    child: Text(state.submitting ? 'Signing in…' : 'Sign in'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => context.go(Routes.guidance),
                    child: const Text('Security guidance'),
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

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.info_outline,
                  color: scheme.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(color: scheme.onSecondaryContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
