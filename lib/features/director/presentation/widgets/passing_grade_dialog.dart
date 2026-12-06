import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/validation/validators.dart';
import '../../../assignments/assignments_strings.dart';
import '../../director_strings.dart';
import '../viewmodels/passing_grade_view_model.dart';

/// Opens the "Passing grade" dialog for one directed offering, starting from
/// its [current] passing grade.
Future<void> showPassingGradeDialog(
  BuildContext context, {
  required String offeringId,
  required double current,
}) => showDialog<void>(
  context: context,
  builder: (context) =>
      PassingGradeDialog(offeringId: offeringId, current: current),
);

/// One number from 0 to 100. Save is disabled while the request runs.
class PassingGradeDialog extends ConsumerStatefulWidget {
  const PassingGradeDialog({
    super.key,
    required this.offeringId,
    required this.current,
  });

  final String offeringId;
  final double current;

  @override
  ConsumerState<PassingGradeDialog> createState() => _PassingGradeDialogState();
}

class _PassingGradeDialogState extends ConsumerState<PassingGradeDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _grade;

  PassingGradeViewModelProvider get _provider =>
      passingGradeViewModelProvider(widget.offeringId);

  @override
  void initState() {
    super.initState();
    _grade = TextEditingController(text: formatMark(widget.current));
  }

  @override
  void dispose() {
    _grade.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(ref.read(_provider.notifier).submit(_grade.text));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    ref.listen(_provider.select((s) => s.saved), (previous, saved) {
      if (!saved) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final view = View.of(context);
      final direction = Directionality.of(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        const SnackBar(content: Text(DirectorStrings.passingGradeSaved)),
      );
      unawaited(
        SemanticsService.sendAnnouncement(
          view,
          DirectorStrings.passingGradeSaved,
          direction,
        ),
      );
    });
    final busy = state.submitting;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text(DirectorStrings.passingGradeTitle),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: FocusTraversalGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _grade,
                      enabled: !busy,
                      autofocus: true,
                      maxLength: 6,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      forceErrorText: state.passingGradeError,
                      onChanged: (_) =>
                          ref.read(_provider.notifier).clearFieldError(),
                      onFieldSubmitted: (_) => busy ? null : _submit(),
                      decoration: const InputDecoration(
                        labelText: DirectorStrings.passingGradeLabel,
                        helperText: DirectorStrings.passingGradeHelp,
                      ),
                      validator: Validators.passingGrade,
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
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(context).pop(),
            child: const Text(DirectorStrings.cancel),
          ),
          FilledButton(
            onPressed: busy ? null : _submit,
            child: Text(busy ? DirectorStrings.saving : DirectorStrings.save),
          ),
        ],
      ),
    );
  }
}
