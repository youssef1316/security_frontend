import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/validation/validators.dart';
import '../../announcements_strings.dart';
import '../../domain/announcement_rules.dart';
import '../viewmodels/announcement_form_view_model.dart';

/// Opens the "New announcement" dialog (staff only).
Future<void> showAnnouncementFormDialog(
  BuildContext context, {
  required String offeringId,
}) => showDialog<void>(
  context: context,
  builder: (context) => AnnouncementFormDialog(offeringId: offeringId),
);

/// Title (required, at most 200) and message (required, at most 10000, many
/// lines). Post is disabled while the request runs.
class AnnouncementFormDialog extends ConsumerStatefulWidget {
  const AnnouncementFormDialog({super.key, required this.offeringId});

  final String offeringId;

  @override
  ConsumerState<AnnouncementFormDialog> createState() =>
      _AnnouncementFormDialogState();
}

class _AnnouncementFormDialogState
    extends ConsumerState<AnnouncementFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();

  AnnouncementFormViewModelProvider get _provider =>
      announcementFormViewModelProvider(widget.offeringId);

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      ref.read(_provider.notifier).submit(title: _title.text, body: _body.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    ref.listen(_provider.select((s) => s.created), (previous, created) {
      if (created == null) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final view = View.of(context);
      final direction = Directionality.of(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        const SnackBar(content: Text(AnnouncementsStrings.posted)),
      );
      unawaited(
        SemanticsService.sendAnnouncement(
          view,
          AnnouncementsStrings.posted,
          direction,
        ),
      );
    });
    final busy = state.submitting;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text(AnnouncementsStrings.newAnnouncement),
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
                      maxLength: announcementTitleMaxLength,
                      forceErrorText: state.titleError,
                      onChanged: (_) =>
                          ref.read(_provider.notifier).clearFieldError('title'),
                      decoration: const InputDecoration(
                        labelText: AnnouncementsStrings.titleLabel,
                      ),
                      validator: (v) =>
                          Validators.required(v, 'Title') ??
                          Validators.maxLen(
                            v?.trim(),
                            announcementTitleMaxLength,
                          ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _body,
                      enabled: !busy,
                      minLines: 4,
                      maxLines: 10,
                      maxLength: announcementBodyMaxLength,
                      keyboardType: TextInputType.multiline,
                      forceErrorText: state.bodyError,
                      onChanged: (_) =>
                          ref.read(_provider.notifier).clearFieldError('body'),
                      decoration: const InputDecoration(
                        labelText: AnnouncementsStrings.bodyLabel,
                        alignLabelWithHint: true,
                      ),
                      validator: (v) =>
                          Validators.required(v, 'Message') ??
                          Validators.maxLen(
                            v?.trim(),
                            announcementBodyMaxLength,
                          ),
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
            child: const Text(AnnouncementsStrings.cancel),
          ),
          FilledButton(
            onPressed: busy ? null : _submit,
            child: Text(
              busy ? AnnouncementsStrings.posting : AnnouncementsStrings.post,
            ),
          ),
        ],
      ),
    );
  }
}
