import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../../director/presentation/viewmodels/departments_view_model.dart';
import '../../admin_strings.dart';

/// The department pick list (`GET /api/departments`). Names are server text:
/// `Text` only. While the list loads it shows a spinner; when it fails it
/// shows a fixed message with "Try again" (the form still works without a
/// department).
class DepartmentDropdown extends ConsumerWidget {
  const DepartmentDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.allowNone = true,
    this.enabled = true,
    this.errorText,
    this.label = AdminStrings.departmentLabel,
  });

  /// The chosen department id, or null for none.
  final String? value;
  final ValueChanged<String?> onChanged;

  /// Whether "No department" is offered. A department that is set cannot be
  /// cleared by the server, so the edit form turns this off.
  final bool allowNone;
  final bool enabled;
  final String? errorText;

  /// The field label; "Department" when a department is required.
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final departments = ref.watch(departmentsProvider);
    if (departments.hasError && !departments.hasValue) {
      return Row(
        children: [
          const Expanded(child: ErrorText(AdminStrings.departmentsFailed)),
          TextButton(
            onPressed: () => ref.invalidate(departmentsProvider),
            child: const Text(AdminStrings.retry),
          ),
        ],
      );
    }
    final list = departments.value;
    if (list == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: CircularProgressIndicator(
            semanticsLabel: AdminStrings.loading,
          ),
        ),
      );
    }
    final known = list.any((d) => d.id == value);
    return DropdownButtonFormField<String?>(
      key: ValueKey('department-${known ? value : null}'),
      initialValue: known ? value : null,
      isExpanded: true,
      forceErrorText: errorText,
      decoration: InputDecoration(
        labelText: label,
        helperText: value != null && !known
            ? AdminStrings.departmentUnknown
            : null,
      ),
      items: [
        if (allowNone)
          const DropdownMenuItem<String?>(
            child: Text(AdminStrings.noDepartment),
          ),
        for (final d in list)
          DropdownMenuItem<String?>(
            value: d.id,
            child: Text(
              '${d.code} · ${d.name}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}
