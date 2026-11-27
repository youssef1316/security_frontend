import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/file_pick_field.dart';
import '../../../../core/ui/widgets/responsive_form.dart';
import '../../../assignments/assignments_providers.dart';
import '../../../assignments/domain/entities/assignment.dart';
import '../../domain/entities/upload_file.dart';
import '../../submissions_strings.dart';
import '../viewmodels/submit_view_model.dart';
import 'receipt_card.dart';

/// The submit form of an assignment: file picker, a late warning (a hint, the
/// server decides), a progress bar and Submit (disabled while uploading). A
/// new submission shows its receipt.
///
/// The page shows this only for a student whose enrolment is not read-only.
class SubmitForm extends ConsumerStatefulWidget {
  const SubmitForm({
    super.key,
    required this.offeringId,
    required this.assignment,
    this.readOnly = false,
  });

  final String offeringId;
  final Assignment assignment;
  final bool readOnly;

  @override
  ConsumerState<SubmitForm> createState() => _SubmitFormState();
}

class _SubmitFormState extends ConsumerState<SubmitForm> {
  UploadFile? _file;

  /// A new key gives a new, empty picker after a successful upload.
  Key _pickerKey = UniqueKey();

  SubmitViewModelProvider get _provider =>
      submitViewModelProvider(widget.offeringId, widget.assignment.id);

  void _onFile(PlatformFile? picked) {
    setState(() {
      _file = picked == null
          ? null
          : UploadFile(
              name: picked.name,
              size: picked.lengthSync() ?? 0,
              readBytes: picked.readAsBytes,
            );
    });
  }

  void _submit() {
    unawaited(
      ref.read(_provider.notifier).submit(_file, readOnly: widget.readOnly),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    ref.listen(_provider.select((s) => s.receipt), (previous, receipt) {
      if (receipt == null) return;
      setState(() {
        _file = null;
        _pickerKey = UniqueKey();
      });
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          '${SubmissionsStrings.receiptAnnouncement} ${receipt.attemptNo}.',
          Directionality.of(context),
        ),
      );
    });
    final isLate = ref.watch(clockProvider)().isAfter(widget.assignment.dueAt);
    final receipt = state.receipt;
    return ResponsiveForm(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      SubmissionsStrings.submitTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilePickField(
                    key: _pickerKey,
                    enabled: !state.uploading,
                    onChanged: _onFile,
                  ),
                  if (state.fileError != null) ...[
                    const SizedBox(height: 8),
                    ErrorText(state.fileError!),
                  ],
                  if (isLate) ...[
                    const SizedBox(height: 12),
                    const _LateWarning(),
                  ],
                  if (state.uploading) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: state.progress,
                      semanticsLabel: SubmissionsStrings.uploadProgress,
                    ),
                  ],
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    ErrorText(state.errorMessage!),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: state.uploading ? null : _submit,
                    child: Text(
                      state.uploading
                          ? SubmissionsStrings.submitting
                          : SubmissionsStrings.submit,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (receipt != null) ReceiptCard(submission: receipt),
        ],
      ),
    );
  }
}

class _LateWarning extends StatelessWidget {
  const _LateWarning();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Icon(Icons.schedule, color: scheme.tertiary, size: 20),
        ),
        const SizedBox(width: 8),
        const Flexible(child: Text(SubmissionsStrings.lateWarning)),
      ],
    );
  }
}
