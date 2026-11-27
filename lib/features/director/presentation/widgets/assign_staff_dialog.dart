import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../announcements/presentation/widgets/paging_bar.dart';
import '../../../assignments/assignments_providers.dart';
import '../../../courses/presentation/widgets/date_time_field.dart';
import '../../director_strings.dart';
import '../../domain/director_rules.dart';
import '../../domain/entities/staff.dart';
import '../viewmodels/assign_staff_view_model.dart';
import '../viewmodels/staff_search_view_model.dart';

/// Opens the "Assign staff" dialog for one directed offering.
Future<void> showAssignStaffDialog(
  BuildContext context, {
  required String offeringId,
}) => showDialog<void>(
  context: context,
  builder: (context) => AssignStaffDialog(offeringId: offeringId),
);

/// Role (TA or Lecturer), a debounced search of the staff directory (name and
/// university ID only), the person to pick, and an optional "valid until"
/// time in the future. Assign is disabled while the request runs.
class AssignStaffDialog extends ConsumerStatefulWidget {
  const AssignStaffDialog({super.key, required this.offeringId});

  final String offeringId;

  @override
  ConsumerState<AssignStaffDialog> createState() => _AssignStaffDialogState();
}

class _AssignStaffDialogState extends ConsumerState<AssignStaffDialog> {
  DateTime? _validUntil;

  AssignStaffViewModelProvider get _provider =>
      assignStaffViewModelProvider(widget.offeringId);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final search = ref.watch(staffSearchViewModelProvider);
    ref.listen(_provider.select((s) => s.assigned), (previous, assigned) {
      if (!assigned) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final view = View.of(context);
      final direction = Directionality.of(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        const SnackBar(content: Text(DirectorStrings.staffAssigned)),
      );
      unawaited(
        SemanticsService.sendAnnouncement(
          view,
          DirectorStrings.staffAssigned,
          direction,
        ),
      );
    });
    final busy = state.submitting;
    final results = search.results;
    final now = ref.read(clockProvider)();
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text(DirectorStrings.assignStaffTitle),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: FocusTraversalGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<StaffRole>(
                    key: const ValueKey('role'),
                    initialValue: state.role,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: DirectorStrings.roleLabel,
                    ),
                    items: [
                      for (final role in StaffRole.values)
                        DropdownMenuItem(value: role, child: Text(role.label)),
                    ],
                    onChanged: busy
                        ? null
                        : (role) {
                            if (role == null) return;
                            ref.read(_provider.notifier).setRole(role);
                            ref
                                .read(staffSearchViewModelProvider.notifier)
                                .setRole(role);
                          },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    enabled: !busy,
                    maxLength: staffSearchMaxLength,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      labelText: DirectorStrings.searchLabel,
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: ref
                        .read(staffSearchViewModelProvider.notifier)
                        .setQuery,
                  ),
                  const SizedBox(height: 8),
                  _Results(
                    loading: search.loading,
                    errorMessage: search.errorMessage,
                    entries: results?.items,
                    selectedId: state.selected?.id,
                    enabled: !busy,
                    onSelect: ref.read(_provider.notifier).select,
                  ),
                  if (results != null)
                    PagingBar(
                      page: results,
                      busy: search.loading,
                      onPageChanged: (p) => unawaited(
                        ref
                            .read(staffSearchViewModelProvider.notifier)
                            .goToPage(p),
                      ),
                    ),
                  if (state.selectionError != null) ...[
                    const SizedBox(height: 8),
                    ErrorText(state.selectionError!),
                  ],
                  const SizedBox(height: 12),
                  DateTimeField(
                    label: DirectorStrings.validUntilLabel,
                    helperText: DirectorStrings.validUntilHelp,
                    clearable: true,
                    enabled: !busy,
                    forceErrorText: state.validUntilError,
                    firstDate: DateTime(now.year, now.month, now.day),
                    onChanged: (value) => _validUntil = value,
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
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(context).pop(),
            child: const Text(DirectorStrings.cancel),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () => unawaited(
                    ref
                        .read(_provider.notifier)
                        .submit(validUntil: _validUntil),
                  ),
            child: Text(
              busy ? DirectorStrings.assigning : DirectorStrings.assign,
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
  final List<StaffDirectoryEntry>? entries;
  final String? selectedId;
  final bool enabled;
  final ValueChanged<StaffDirectoryEntry> onSelect;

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
        child: Center(child: Text(DirectorStrings.noPeople)),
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
                      semanticLabel: DirectorStrings.selected,
                    )
                  : null,
              onTap: () => onSelect(entry),
            ),
        ],
      ),
    );
  }
}
