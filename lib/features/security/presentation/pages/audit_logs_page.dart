import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/utils/date_format.dart';
import '../../domain/entities/audit_entry.dart';
import '../../security_strings.dart';
import '../viewmodels/audit_view_models.dart';
import '../viewmodels/report_filter_state.dart';
import '../widgets/audit_details_dialog.dart';
import '../widgets/report_cells.dart';
import '../widgets/report_filter_bar.dart';
import '../widgets/report_page_shell.dart';

/// `/admin/security/audit-logs`: the audit log of a period, newest first. A
/// row opens a dialog with the old and new values as plain text. The server
/// sends no values for `grade.*` rows, and this page adds none.
class AuditLogsPage extends ConsumerStatefulWidget {
  const AuditLogsPage({super.key});

  @override
  ConsumerState<AuditLogsPage> createState() => _AuditLogsPageState();
}

class _AuditLogsPageState extends ConsumerState<AuditLogsPage>
    with ReportFormMixin<AuditLogsPage> {
  final TextEditingController _action = TextEditingController();
  final TextEditingController _userId = TextEditingController();
  final TextEditingController _entityType = TextEditingController();
  final TextEditingController _ip = TextEditingController();

  @override
  void dispose() {
    _action.dispose();
    _userId.dispose();
    _entityType.dispose();
    _ip.dispose();
    super.dispose();
  }

  void _apply() => ref
      .read(auditFiltersViewModelProvider.notifier)
      .apply(
        span: span,
        action: _action.text,
        userId: _userId.text,
        entityType: _entityType.text,
        ip: _ip.text,
      );

  void _clear() {
    setState(resetRange);
    _action.clear();
    _userId.clear();
    _entityType.clear();
    _ip.clear();
    ref.read(auditFiltersViewModelProvider.notifier).clear();
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String? error,
  ) => TextField(
    controller: controller,
    autocorrect: false,
    enableSuggestions: false,
    onSubmitted: (_) => _apply(),
    decoration: InputDecoration(labelText: label, errorText: error),
  );

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(auditFiltersViewModelProvider);
    final rows = ref.watch(auditListViewModelProvider);
    final errors = {...serverFieldErrors(rows.error), ...filters.errors};
    return ReportPageShell(
      title: SecurityStrings.auditLogsTitle,
      notice: filters.notice,
      filterBar: ReportFilterBar(
        generation: formGeneration,
        onRangeChanged: onRangeChanged,
        rangeError: errors[FilterField.range],
        onApply: _apply,
        onClear: _clear,
        fields: [
          _field(
            _action,
            SecurityStrings.actionLabel,
            errors[FilterField.action],
          ),
          _field(
            _userId,
            SecurityStrings.userIdLabel,
            errors[FilterField.userId],
          ),
          _field(
            _entityType,
            SecurityStrings.entityTypeLabel,
            errors[FilterField.entityType],
          ),
          _field(_ip, SecurityStrings.ipLabel, errors[FilterField.ip]),
        ],
      ),
      body: ReportBody<AuditEntry>(
        value: rows,
        onRetry: () => ref.invalidate(auditListViewModelProvider),
        data: (page) => PagedTable<AuditEntry>(
          emptyText: SecurityStrings.noAuditRows,
          page: page,
          onPageChanged: (p) =>
              ref.read(auditListViewModelProvider.notifier).goToPage(p),
          onRowTap: (entry) => showAuditDetailsDialog(context, entry),
          columns: [
            PagedColumn(
              'Occurred at',
              (e) => Text(formatDateTime(e.occurredAt)),
            ),
            PagedColumn('User email', (e) => textCell(e.userEmail)),
            PagedColumn('Action', (e) => textCell(e.action)),
            PagedColumn('Entity type', (e) => textCell(e.entityType)),
            PagedColumn('Entity ID', (e) => selectableCell(e.entityId)),
            PagedColumn('IP address', (e) => textCell(e.ipAddress)),
            PagedColumn(
              'Correlation ID',
              (e) => selectableCell(e.correlationId),
            ),
          ],
          rowActions: (entry) => [
            TextButton(
              onPressed: () => showAuditDetailsDialog(context, entry),
              child: const Text(SecurityStrings.details),
            ),
          ],
        ),
      ),
    );
  }
}
