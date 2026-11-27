import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../../../announcements/presentation/widgets/paging_bar.dart';
import '../../../courses/courses_providers.dart';
import '../../domain/entities/access_report.dart';
import '../../security_strings.dart';
import '../viewmodels/access_report_view_models.dart';
import '../viewmodels/report_filter_state.dart';
import '../widgets/access_user_section.dart';
import '../widgets/report_filter_bar.dart';
import '../widgets/report_page_shell.dart';

/// `/admin/reports/access`: one section per user (roles, sessions, login
/// attempts, privileged actions, access denied count) and a CSV download.
/// [initialUserId] comes from the route `?userId=`: it is already checked as
/// a UUID (an invalid one is dropped before it gets here).
class AccessReportPage extends ConsumerStatefulWidget {
  const AccessReportPage({super.key, this.initialUserId});

  final String? initialUserId;

  @override
  ConsumerState<AccessReportPage> createState() => _AccessReportPageState();
}

class _AccessReportPageState extends ConsumerState<AccessReportPage>
    with ReportFormMixin<AccessReportPage> {
  late final TextEditingController _userId = TextEditingController(
    text: widget.initialUserId ?? '',
  );

  @override
  void dispose() {
    _userId.dispose();
    super.dispose();
  }

  AccessFiltersViewModelProvider get _filtersProvider =>
      accessFiltersViewModelProvider(widget.initialUserId);

  AccessReportViewModelProvider get _listProvider =>
      accessReportViewModelProvider(widget.initialUserId);

  void _apply() => ref
      .read(_filtersProvider.notifier)
      .apply(span: span, userId: _userId.text);

  void _clear() {
    setState(resetRange);
    _userId.clear();
    ref.read(_filtersProvider.notifier).clear();
  }

  /// The CSV of the filters the table shows (not the unsent form).
  void _download() {
    final query = ref.read(_filtersProvider).query;
    try {
      ref.read(fileDownloaderProvider)(
        ApiPaths.accessReportCsv(
          from: query.span?.from,
          to: query.span?.toExclusive,
          userId: query.userId,
        ),
      );
    } on ArgumentError {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text(SecurityStrings.downloadFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(_filtersProvider);
    final report = ref.watch(_listProvider);
    final errors = {...serverFieldErrors(report.error), ...filters.errors};
    final theme = Theme.of(context);
    return ReportPageShell(
      title: SecurityStrings.accessReportTitle,
      notice: filters.notice,
      filterBar: ReportFilterBar(
        generation: formGeneration,
        onRangeChanged: onRangeChanged,
        rangeError: errors[FilterField.range],
        onApply: _apply,
        onClear: _clear,
        fields: [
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
        ],
      ),
      extras: [
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _download,
            icon: const Icon(Icons.download),
            label: const Text(SecurityStrings.downloadCsv),
          ),
        ),
        const SizedBox(height: 4),
        Text(SecurityStrings.csvNote, style: theme.textTheme.bodySmall),
      ],
      body: ReportBody<AccessUserReport>(
        value: report,
        onRetry: () => ref.invalidate(_listProvider),
        data: (page) => _Sections(
          page: page,
          busy: report.isLoading,
          onPageChanged: (p) => ref.read(_listProvider.notifier).goToPage(p),
        ),
      ),
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections({
    required this.page,
    required this.busy,
    required this.onPageChanged,
  });

  final Paged<AccessUserReport> page;
  final bool busy;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    if (page.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text(SecurityStrings.noAccessUsers)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in page.items) AccessUserSection(report: item),
        PagingBar(page: page, busy: busy, onPageChanged: onPageChanged),
      ],
    );
  }
}
