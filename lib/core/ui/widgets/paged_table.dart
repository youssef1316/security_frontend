import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../network/paged.dart';
import '../app_theme.dart';
import '../breakpoints.dart';

/// One column. The same definition drives the table (from 600 wide) and the
/// card list (below 600): [label] is the header or the row label, [cell]
/// builds the value.
class PagedColumn<T> {
  const PagedColumn(this.label, this.cell, {this.numeric = false});

  final String label;
  final Widget Function(T item) cell;
  final bool numeric;
}

/// A server-paged list: a [DataTable] on medium windows and wider, a list of
/// [Card]s on compact ones, with previous/next controls. Pages are 1-based.
class PagedTable<T> extends StatefulWidget {
  const PagedTable({
    super.key,
    required this.columns,
    required this.page,
    required this.onPageChanged,
    this.emptyText = 'Nothing to show yet.',
    this.rowActions,
    this.onRowTap,
    this.showPaging = true,
  });

  final List<PagedColumn<T>> columns;
  final Paged<T> page;
  final ValueChanged<int> onPageChanged;
  final String emptyText;
  final List<Widget> Function(T item)? rowActions;
  final ValueChanged<T>? onRowTap;

  /// False for a list that is shown whole (one section of a grouped list):
  /// the previous/next controls are left out.
  final bool showPaging;

  @override
  State<PagedTable<T>> createState() => _PagedTableState<T>();
}

class _PagedTableState<T> extends State<PagedTable<T>> {
  final ScrollController _horizontal = ScrollController();

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    if (page.items.isEmpty && page.totalCount == 0) {
      return _EmptyState(widget.emptyText);
    }
    final compact = WindowSize.of(context) == WindowSize.compact;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (page.items.isEmpty)
          _EmptyState(widget.emptyText)
        else if (compact)
          _buildCards(context)
        else
          _buildTable(context),
        if (widget.showPaging) ...[
          const SizedBox(height: 8),
          PagingControls(page: page, onPageChanged: widget.onPageChanged),
        ],
      ],
    );
  }

  Widget _buildTable(BuildContext context) {
    final rowActions = widget.rowActions;
    final onRowTap = widget.onRowTap;
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(panelRadius);
    // The table is one white panel with a hairline edge, like a card.
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: radius,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: _tableBody(rowActions, onRowTap),
      ),
    );
  }

  Widget _tableBody(
    List<Widget> Function(T item)? rowActions,
    ValueChanged<T>? onRowTap,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) => Scrollbar(
        controller: _horizontal,
        child: SingleChildScrollView(
          controller: _horizontal,
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              showCheckboxColumn: false,
              // Rows grow with their content (for example several wrapped
              // chips) instead of clipping at the default 48 px.
              dataRowMinHeight: 52,
              dataRowMaxHeight: double.infinity,
              columns: [
                for (final column in widget.columns)
                  DataColumn(
                    label: Text(column.label),
                    numeric: column.numeric,
                  ),
                if (rowActions != null)
                  const DataColumn(label: Text('Actions')),
              ],
              rows: [
                for (final item in widget.page.items)
                  DataRow(
                    onSelectChanged: onRowTap == null
                        ? null
                        : (_) => onRowTap(item),
                    cells: [
                      for (final column in widget.columns)
                        DataCell(
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: column.cell(item),
                          ),
                        ),
                      if (rowActions != null)
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: rowActions(item),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCards(BuildContext context) {
    final rowActions = widget.rowActions;
    final onRowTap = widget.onRowTap;
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in widget.page.items)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onRowTap == null ? null : () => onRowTap(item),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final column in widget.columns)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                '${column.label}:',
                                style: labelStyle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 3,
                              // Values line up under each other; numbers
                              // align right only in the table.
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: column.cell(item),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (rowActions != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 8,
                          runSpacing: 8,
                          children: rowActions(item),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The empty list: the existing text, centred in muted ink on a white sheet
/// with a hairline edge. A [DecoratedBox], not a [Card] (the compact table
/// test counts cards).
class _EmptyState extends StatelessWidget {
  const _EmptyState(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(panelRadius),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The previous/next controls under a server-paged list. Pages are 1-based.
class PagingControls extends StatelessWidget {
  const PagingControls({
    super.key,
    required this.page,
    required this.onPageChanged,
  });

  final Paged<dynamic> page;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final totalPages = math.max(page.totalPages, 1);
    final count = page.totalCount;
    final label =
        'Page ${page.page} of $totalPages · $count '
        '${count == 1 ? 'item' : 'items'}';
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Previous page',
          icon: const Icon(Icons.chevron_left),
          onPressed: page.hasPrevious
              ? () => onPageChanged(page.page - 1)
              : null,
        ),
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Next page',
          icon: const Icon(Icons.chevron_right),
          onPressed: page.hasNext ? () => onPageChanged(page.page + 1) : null,
        ),
      ],
    );
  }
}
