import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/validation/validators.dart';
import '../../../courses/presentation/widgets/date_time_field.dart';
import '../../assignments_strings.dart';
import '../../domain/assignment_rules.dart';
import '../../domain/entities/assignment.dart';
import '../viewmodels/assignment_form_view_model.dart';

/// Opens the "New assignment" dialog, or "Edit" when [existing] is given.
Future<void> showAssignmentFormDialog(
  BuildContext context, {
  required String offeringId,
  Assignment? existing,
}) => showDialog<void>(
  context: context,
  builder: (context) =>
      AssignmentFormDialog(offeringId: offeringId, existing: existing),
);

/// Title, instructions, due date and time, maximum mark. The due date is
/// picked in local time and sent as UTC ISO 8601. Save is disabled while the
/// request runs.
class AssignmentFormDialog extends ConsumerStatefulWidget {
  const AssignmentFormDialog({
    super.key,
    required this.offeringId,
    this.existing,
  });

  final String offeringId;
  final Assignment? existing;

  @override
  ConsumerState<AssignmentFormDialog> createState() =>
      _AssignmentFormDialogState();
}

class _AssignmentFormDialogState extends ConsumerState<AssignmentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _instructions;
  late final TextEditingController _maxMark;
  DateTime? _dueAt;

  AssignmentFormViewModelProvider get _provider =>
      assignmentFormViewModelProvider(widget.offeringId, widget.existing?.id);

  @override
  void initState() {
    super.initState();
    final a = widget.existing;
    _title = TextEditingController(text: a?.title ?? '');
    _instructions = TextEditingController(text: a?.instructions ?? '');
    _maxMark = TextEditingController(
      text: a == null ? '' : formatMark(a.maxMark),
    );
    _dueAt = a?.dueAt.toLocal();
  }

  @override
  void dispose() {
    _title.dispose();
    _instructions.dispose();
    _maxMark.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      ref
          .read(_provider.notifier)
          .submit(
            title: _title.text,
            instructions: _instructions.text,
            dueAt: _dueAt,
            maxMarkText: _maxMark.text,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final editing = widget.existing != null;
    ref.listen(_provider.select((s) => s.saved), (previous, saved) {
      if (saved == null) return;
      final message = editing
          ? AssignmentsStrings.updated
          : AssignmentsStrings.created;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final view = View.of(context);
      final direction = Directionality.of(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(SnackBar(content: Text(message)));
      unawaited(SemanticsService.sendAnnouncement(view, message, direction));
    });
    final busy = state.submitting;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text(
          editing
              ? AssignmentsStrings.editAssignmentTitle
              : AssignmentsStrings.newAssignment,
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: FocusTraversalGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _title,
                      enabled: !busy,
                      maxLength: assignmentTitleMaxLength,
                      forceErrorText: state.titleError,
                      onChanged: (_) =>
                          ref.read(_provider.notifier).clearFieldError('title'),
                      decoration: const InputDecoration(
                        labelText: AssignmentsStrings.titleLabel,
                      ),
                      validator: (v) =>
                          Validators.required(v, 'Title') ??
                          Validators.maxLen(
                            v?.trim(),
                            assignmentTitleMaxLength,
                          ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _instructions,
                      enabled: !busy,
                      minLines: 3,
                      maxLines: 8,
                      maxLength: assignmentInstructionsMaxLength,
                      keyboardType: TextInputType.multiline,
                      forceErrorText: state.instructionsError,
                      onChanged: (_) => ref
                          .read(_provider.notifier)
                          .clearFieldError('instructions'),
                      decoration: const InputDecoration(
                        labelText: AssignmentsStrings.instructionsLabel,
                        alignLabelWithHint: true,
                      ),
                      validator: (v) => Validators.maxLen(
                        v?.trim(),
                        assignmentInstructionsMaxLength,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DateTimeField(
                      label: AssignmentsStrings.dueLabel,
                      initialValue: _dueAt,
                      enabled: !busy,
                      forceErrorText: state.dueAtError,
                      validator: dueAtError,
                      onChanged: (v) {
                        _dueAt = v;
                        ref.read(_provider.notifier).clearFieldError('dueAt');
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _maxMark,
                      enabled: !busy,
                      maxLength: 6,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      forceErrorText: state.maxMarkError,
                      onChanged: (_) => ref
                          .read(_provider.notifier)
                          .clearFieldError('maxMark'),
                      decoration: const InputDecoration(
                        labelText: AssignmentsStrings.maxMarkLabel,
                        helperText: AssignmentsStrings.maxMarkHelp,
                      ),
                      validator: Validators.maxMark,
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
            child: const Text(AssignmentsStrings.cancel),
          ),
          FilledButton(
            onPressed: busy ? null : _submit,
            child: Text(
              busy ? AssignmentsStrings.saving : AssignmentsStrings.save,
            ),
          ),
        ],
      ),
    );
  }
}
