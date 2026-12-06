import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/utils/week_groups.dart';
import '../../../../core/validation/validators.dart';
import '../../../courses/presentation/widgets/date_time_field.dart';
import '../../assignments_strings.dart';
import '../../domain/assignment_rules.dart';
import '../../domain/assignment_weights.dart';
import '../../domain/entities/assignment.dart';
import '../viewmodels/assignment_form_view_model.dart';
import '../viewmodels/assignments_view_model.dart';

/// Opens the "New assignment" dialog, or "Edit" when [existing] is given.
/// [initialWeek] preselects the week of a new assignment.
Future<void> showAssignmentFormDialog(
  BuildContext context, {
  required String offeringId,
  Assignment? existing,
  int? initialWeek,
}) => showDialog<void>(
  context: context,
  builder: (context) => AssignmentFormDialog(
    offeringId: offeringId,
    existing: existing,
    initialWeek: initialWeek,
  ),
);

/// Title, instructions, due date and time, maximum mark, Graded with its
/// weight (and how much of the 100% the other graded assignments use), and
/// the week. The due date is
/// picked in local time and sent as UTC ISO 8601. Save is disabled while the
/// request runs.
class AssignmentFormDialog extends ConsumerStatefulWidget {
  const AssignmentFormDialog({
    super.key,
    required this.offeringId,
    this.existing,
    this.initialWeek,
  });

  final String offeringId;
  final Assignment? existing;

  /// The week of a new assignment when the dialog opens (null = General).
  /// Ignored when editing: the assignment keeps its own week.
  final int? initialWeek;

  @override
  ConsumerState<AssignmentFormDialog> createState() =>
      _AssignmentFormDialogState();
}

class _AssignmentFormDialogState extends ConsumerState<AssignmentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _instructions;
  late final TextEditingController _maxMark;
  late final TextEditingController _weight;
  DateTime? _dueAt;
  bool _isGraded = false;
  int? _week;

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
    _isGraded = a?.isGraded ?? false;
    final weight = a?.weightPercent;
    _weight = TextEditingController(
      text: weight == null ? '' : formatMark(weight),
    );
    _week = a == null ? widget.initialWeek : a.weekNumber;
  }

  @override
  void dispose() {
    _title.dispose();
    _instructions.dispose();
    _maxMark.dispose();
    _weight.dispose();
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
            isGraded: _isGraded,
            weightText: _weight.text,
            weekNumber: _week,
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
    // The other graded assignments of the offering (this one left out).
    final others = ref
        .watch(assignmentsViewModelProvider(widget.offeringId))
        .value;
    final used = others == null
        ? null
        : usedWeight(others, excludeId: widget.existing?.id);
    final left = others == null
        ? null
        : remainingWeight(others, excludeId: widget.existing?.id);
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
                    const SizedBox(height: 8),
                    SwitchListTile(
                      key: const ValueKey('assignment-graded'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text(AssignmentsStrings.gradedLabel),
                      subtitle: const Text(AssignmentsStrings.gradedHelp),
                      value: _isGraded,
                      onChanged: busy
                          ? null
                          : (v) => setState(() => _isGraded = v),
                    ),
                    if (_isGraded) ...[
                      TextFormField(
                        key: const ValueKey('assignment-weight'),
                        controller: _weight,
                        enabled: !busy,
                        maxLength: 6,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        forceErrorText: state.weightError,
                        onChanged: (_) => ref
                            .read(_provider.notifier)
                            .clearFieldError('weight'),
                        decoration: const InputDecoration(
                          labelText: AssignmentsStrings.weightLabel,
                          helperText: AssignmentsStrings.weightHelp,
                        ),
                        validator: (v) =>
                            Validators.weightPercent(v, remaining: left),
                      ),
                      if (used != null && left != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            '${weightUsedText(used)} by the other graded '
                            'assignments. ${weightLeftText(left)}.',
                            key: const ValueKey('weight-used'),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                    ],
                    DropdownButtonFormField<int?>(
                      key: const ValueKey('assignment-week'),
                      initialValue: _week,
                      isExpanded: true,
                      forceErrorText: state.weekError,
                      decoration: const InputDecoration(
                        labelText: AssignmentsStrings.weekLabel,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          child: Text(AssignmentsStrings.noWeek),
                        ),
                        for (var w = 1; w <= defaultWeekCount; w++)
                          DropdownMenuItem<int?>(
                            value: w,
                            child: Text(weekLabel(w)),
                          ),
                      ],
                      onChanged: busy ? null : (w) => setState(() => _week = w),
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
