import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A password input with a show/hide button.
///
/// Security notes:
/// - It always starts hidden. Showing the password needs a deliberate tap on
///   the eye button, and the choice is never stored (a new page starts hidden).
/// - Autocorrect and suggestions stay off in both states, so the browser does
///   not learn the password as a typed word.
/// - The autofill hint stays on in both states, so password managers keep
///   working (the security guidance page recommends them).
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.autofillHint,
    this.errorText,
    this.validator,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
    this.maxLength = 128,
  });

  final TextEditingController controller;
  final String label;

  /// For example [AutofillHints.password] or [AutofillHints.newPassword].
  final String autofillHint;
  final String? errorText;
  final String? Function(String?)? validator;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;
  final int maxLength;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final onSubmitted = widget.onSubmitted;
    return TextFormField(
      controller: widget.controller,
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: widget.errorText,
        suffixIcon: IconButton(
          tooltip: _visible ? 'Hide password' : 'Show password',
          icon: Icon(_visible ? Icons.visibility_off : Icons.visibility),
          onPressed: () => setState(() => _visible = !_visible),
        ),
      ),
      obscureText: !_visible,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [widget.autofillHint],
      textInputAction: widget.textInputAction,
      inputFormatters: [LengthLimitingTextInputFormatter(widget.maxLength)],
      validator: widget.validator,
      onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
    );
  }
}
