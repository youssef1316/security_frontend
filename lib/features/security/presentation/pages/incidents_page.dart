import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/utils/date_format.dart';
import '../../domain/entities/incident.dart';
import '../../domain/entities/report_queries.dart';
import '../../security_strings.dart';
import '../viewmodels/incident_view_models.dart';
import '../viewmodels/report_filter_state.dart';
import '../widgets/report_cells.dart';
import '../widgets/report_filter_bar.dart';
import '../widgets/report_page_shell.dart';

/// `/admin/security/incidents`: the incidents of a period, newest first.
/// Every value is server text, shown as plain text.
class IncidentsPage extends ConsumerStatefulWidget {
  const IncidentsPage({super.key});

  @override
  ConsumerState<IncidentsPage> createState() => _IncidentsPageState();
}

class _IncidentsPageState extends ConsumerState<IncidentsPage>
    with ReportFormMixin<IncidentsPage> {
  final TextEditingController _userId = TextEditingController();
  final TextEditingController _ip = TextEditingController();
  IncidentType? _type;

  @override
  void dispose() {
    _userId.dispose();
    _ip.dispose();
    super.dispose();
  }

  void _apply() => ref
      .read(incidentFiltersViewModelProvider.notifier)
      .apply(span: span, type: _type, userId: _userId.text, ip: _ip.text);

  void _clear() {
    setState(() {
      resetRange();
      _type = null;
    });
    _userId.clear();
    _ip.clear();
    ref.read(incidentFiltersViewModelProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(incidentFiltersViewModelProvider);
    final incidents = ref.watch(incidentListViewModelProvider);
    final errors = {...serverFieldErrors(incidents.error), ...filters.errors};
    return ReportPageShell(
      title: SecurityStrings.incidentsTitle,
      notice: filters.notice,
      filterBar: ReportFilterBar(
        generation: formGeneration,
        onRangeChanged: onRangeChanged,
        rangeError: errors[FilterField.range],
        onApply: _apply,
        onClear: _clear,
        fields: [
          DropdownButtonFormField<IncidentType?>(
            key: ValueKey('type-$formGeneration'),
            initialValue: _type,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: SecurityStrings.typeLabel,
              errorText: errors[FilterField.type],
            ),
            items: [
              const DropdownMenuItem<IncidentType?>(
                child: Text(SecurityStrings.allTypes),
              ),
              for (final type in IncidentType.values)
                DropdownMenuItem<IncidentType?>(
                  value: type,
                  child: Text(
                    incidentTypeLabel(type),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) => setState(() => _type = value),
          ),
          TextField(
            controller: _userId,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _apply(),
            decoration: InputDecoration(
              labelText: SecurityStrings.userIdLabel,
              errorText: errors[FilterField.userId],
            ),
          ),
          TextField(
            controller: _ip,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _apply(),
            decoration: InputDecoration(
              labelText: SecurityStrings.ipLabel,
              errorText: errors[FilterField.ip],
            ),
          ),
        ],
      ),
      body: ReportBody<Incident>(
        value: incidents,
        onRetry: () => ref.invalidate(incidentListViewModelProvider),
        data: (page) => PagedTable<Incident>(
          emptyText: SecurityStrings.noIncidents,
          page: page,
          onPageChanged: (p) =>
              ref.read(incidentListViewModelProvider.notifier).goToPage(p),
          columns: [
            PagedColumn(
              'Occurred at',
              (i) => Text(formatDateTime(i.occurredAt)),
            ),
            PagedColumn('Type', (i) => Text(incidentTypeLabel(i.type))),
            PagedColumn('Email', (i) => textCell(i.email)),
            PagedColumn('IP address', (i) => textCell(i.ipAddress)),
            PagedColumn(
              'Count',
              (i) => Text(i.count?.toString() ?? SecurityStrings.none),
              numeric: true,
            ),
            PagedColumn('Detail', (i) => textCell(i.detail, maxWidth: 280)),
            PagedColumn(
              'Correlation ID',
              (i) => selectableCell(i.correlationId),
            ),
          ],
        ),
      ),
    );
  }
}
