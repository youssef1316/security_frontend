import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/file_pick_field.dart';
import '../../../../core/utils/week_groups.dart';
import '../../../../core/validation/validators.dart';
import '../../../submissions/domain/entities/upload_file.dart';
import '../../courses_strings.dart';
import '../../domain/material_rules.dart';
import '../viewmodels/upload_material_view_model.dart';
import 'date_time_field.dart';

/// Opens the "Upload material" dialog (staff only). [initialWeek] preselects
/// the week (the week page the dialog was opened from).
Future<void> showMaterialUploadDialog(
  BuildContext context, {
  required String offeringId,
  int? initialWeek,
}) => showDialog<void>(
  context: context,
  builder: (context) =>
      MaterialUploadDialog(offeringId: offeringId, initialWeek: initialWeek),
);

/// Title (optional), "Visible from" (optional), the file, a progress bar. The
/// Upload button is disabled while the upload runs. The dialog closes when the
/// server answers `201`.
class MaterialUploadDialog extends ConsumerStatefulWidget {
  const MaterialUploadDialog({
    super.key,
    required this.offeringId,
    this.initialWeek,
  });

  final String offeringId;

  /// The week selected when the dialog opens (null = General).
  final int? initialWeek;

  @override
  ConsumerState<MaterialUploadDialog> createState() =>
      _MaterialUploadDialogState();
}

class _MaterialUploadDialogState extends ConsumerState<MaterialUploadDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  DateTime? _visibleFrom;
  UploadFile? _file;
  bool _hidden = false;
  late int? _week = widget.initialWeek;

  UploadMaterialViewModelProvider get _provider =>
      uploadMaterialViewModelProvider(widget.offeringId);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _onFile(PlatformFile? picked) {
    ref.read(_provider.notifier).clearFieldError('file');
    _file = picked == null
        ? null
        : UploadFile(
            name: picked.name,
            size: picked.lengthSync() ?? 0,
            readBytes: picked.readAsBytes,
          );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      ref
          .read(_provider.notifier)
          .upload(
            title: _title.text,
            visibleFrom: _visibleFrom,
            file: _file,
            hidden: _hidden,
            week: _week,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    ref.listen(_provider.select((s) => s.uploaded), (previous, uploaded) {
      if (!uploaded) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final view = View.of(context);
      final direction = Directionality.of(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        const SnackBar(content: Text(CoursesStrings.materialUploaded)),
      );
      unawaited(
        SemanticsService.sendAnnouncement(
          view,
          CoursesStrings.materialUploaded,
          direction,
        ),
      );
    });
    return PopScope(
      canPop: !state.uploading,
      child: AlertDialog(
        title: const Text(CoursesStrings.uploadMaterial),
        content: SizedBox(
          width: 480,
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
                      enabled: !state.uploading,
                      maxLength: materialTitleMaxLength,
                      forceErrorText: state.titleError,
                      onChanged: (_) =>
                          ref.read(_provider.notifier).clearFieldError('title'),
                      decoration: const InputDecoration(
                        labelText: CoursesStrings.titleLabel,
                        helperText: CoursesStrings.titleHelp,
                      ),
                      validator: (v) =>
                          Validators.maxLen(v?.trim(), materialTitleMaxLength),
                    ),
                    const SizedBox(height: 8),
                    DateTimeField(
                      label: CoursesStrings.visibleFromLabel,
                      helperText: CoursesStrings.visibleFromHelp,
                      enabled: !state.uploading,
                      clearable: true,
                      forceErrorText: state.visibleFromError,
                      onChanged: (v) {
                        _visibleFrom = v;
                        ref
                            .read(_provider.notifier)
                            .clearFieldError('visibleFrom');
                      },
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int?>(
                      key: const ValueKey('material-week'),
                      initialValue: _week,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: CoursesStrings.weekLabel,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          child: Text(CoursesStrings.noWeek),
                        ),
                        for (var w = 1; w <= defaultWeekCount; w++)
                          DropdownMenuItem<int?>(
                            value: w,
                            child: Text(weekLabel(w)),
                          ),
                      ],
                      onChanged: state.uploading
                          ? null
                          : (w) => setState(() => _week = w),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      key: const ValueKey('material-hidden'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text(CoursesStrings.hideFromStudents),
                      subtitle: const Text(CoursesStrings.hideFromStudentsHelp),
                      value: _hidden,
                      onChanged: state.uploading
                          ? null
                          : (v) => setState(() => _hidden = v),
                    ),
                    const SizedBox(height: 8),
                    FilePickField(
                      enabled: !state.uploading,
                      onChanged: _onFile,
                    ),
                    if (state.fileError != null) ...[
                      const SizedBox(height: 8),
                      ErrorText(state.fileError!),
                    ],
                    if (state.uploading) ...[
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: state.progress,
                        semanticsLabel: CoursesStrings.uploadProgress,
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
        ),
        actions: [
          TextButton(
            onPressed: state.uploading
                ? null
                : () => Navigator.of(context).pop(),
            child: const Text(CoursesStrings.cancel),
          ),
          FilledButton(
            onPressed: state.uploading ? null : _submit,
            child: Text(
              state.uploading
                  ? CoursesStrings.uploading
                  : CoursesStrings.upload,
            ),
          ),
        ],
      ),
    );
  }
}
