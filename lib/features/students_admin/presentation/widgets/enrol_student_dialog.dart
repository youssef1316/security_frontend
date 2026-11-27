import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../announcements/presentation/widgets/paging_bar.dart';
import '../../domain/entities/student_lookup_entry.dart';
import '../../domain/students_admin_rules.dart';
import '../../students_admin_strings.dart';
import '../viewmodels/enrol_student_view_model.dart';
import '../viewmodels/student_search_view_model.dart';

/// Opens the "Enrol a student" dialog for one offering.
Future<void> showEnrolStudentDialog(
  BuildContext context, {
  required String offeringId,
}) => showDialog<void>(
  context: context,
  builder: (context) => EnrolStudentDialog(offeringId: offeringId),
);

/// A debounced search of the student lookup (name and university ID only,
/// never email), the person to pick, and Enrol. Enrol is disabled while the
/// request runs.
class EnrolStudentDialog extends ConsumerWidget {
  const EnrolStudentDialog({super.key, required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = enrolStudentViewModelProvider(offeringId);
    final state = ref.watch(provider);
    final search = ref.watch(studentSearchViewModelProvider);
    ref.listen(provider.select((s) => s.enrolled), (previous, enrolled) {
      if (!enrolled) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final view = View.of(context);
      final direction = Directionality.of(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        const SnackBar(content: Text(StudentsAdminStrings.enrolled)),
      );
      unawaited(
        SemanticsService.sendAnnouncement(
          view,
          StudentsAdminStrings.enrolled,
          direction,
        ),
      );
    });
    final busy = state.submitting;
    final results = search.results;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text(StudentsAdminStrings.enrolDialogTitle),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: FocusTraversalGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    enabled: !busy,
                    maxLength: studentSearchMaxLength,
                    textInputAction: TextInputAction.search,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: StudentsAdminStrings.searchLabel,
                      prefixIcon: const Icon(Icons.search),
                      errorText: search.queryError,
                    ),
                    onChanged: ref
                        .read(studentSearchViewModelProvider.notifier)
                        .setQuery,
                  ),
                  const SizedBox(height: 8),
                  _Results(
                    loading: search.loading,
                    errorMessage: search.errorMessage,
                    entries: results?.items,
                    selectedId: state.selected?.id,
                    enabled: !busy,
                    onSelect: ref.read(provider.notifier).select,
                  ),
                  if (results != null)
                    PagingBar(
                      page: results,
                      busy: search.loading,
                      onPageChanged: (p) => unawaited(
                        ref
                            .read(studentSearchViewModelProvider.notifier)
                            .goToPage(p),
                      ),
                    ),
                  if (state.selectionError != null) ...[
                    const SizedBox(height: 8),
                    ErrorText(state.selectionError!),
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
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(context).pop(),
            child: const Text(StudentsAdminStrings.cancel),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () => unawaited(ref.read(provider.notifier).submit()),
            child: Text(
              busy
                  ? StudentsAdminStrings.enrolling
                  : StudentsAdminStrings.enrol,
            ),
          ),
        ],
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.loading,
    required this.errorMessage,
    required this.entries,
    required this.selectedId,
    required this.enabled,
    required this.onSelect,
  });

  final bool loading;
  final String? errorMessage;
  final List<StudentLookupEntry>? entries;
  final String? selectedId;
  final bool enabled;
  final ValueChanged<StudentLookupEntry> onSelect;

  @override
  Widget build(BuildContext context) {
    final list = entries;
    if (errorMessage != null) return ErrorText(errorMessage!);
    if (list == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: CircularProgressIndicator(semanticsLabel: 'Loading'),
        ),
      );
    }
    if (list.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: Text(StudentsAdminStrings.noPeople)),
      );
    }
    return Opacity(
      opacity: loading ? 0.6 : 1,
      child: Column(
        children: [
          for (final entry in list)
            ListTile(
              dense: true,
              enabled: enabled,
              selected: entry.id == selectedId,
              // Name and university ID are server text: `Text` only.
              title: Text(entry.fullName),
              subtitle: Text(entry.universityId ?? '–'),
              trailing: entry.id == selectedId
                  ? const Icon(
                      Icons.check_circle,
                      semanticLabel: StudentsAdminStrings.selected,
                    )
                  : null,
              onTap: () => onSelect(entry),
            ),
        ],
      ),
    );
  }
}
