import 'package:flutter/material.dart';

import '../../network/paged.dart';
import 'paged_table.dart';

/// A [PagedTable] for a list that is already complete (no paging controls).
/// Same columns, row actions, row tap and empty text.
class ListTable<T> extends StatelessWidget {
  const ListTable({
    super.key,
    required this.items,
    required this.columns,
    this.emptyText = 'Nothing to show yet.',
    this.rowActions,
    this.onRowTap,
  });

  final List<T> items;
  final List<PagedColumn<T>> columns;
  final String emptyText;
  final List<Widget> Function(T item)? rowActions;
  final ValueChanged<T>? onRowTap;

  @override
  Widget build(BuildContext context) {
    return PagedTable<T>(
      columns: columns,
      page: Paged<T>(
        items: items,
        page: 1,
        pageSize: items.isEmpty ? 1 : items.length,
        totalCount: items.length,
        totalPages: items.isEmpty ? 0 : 1,
      ),
      onPageChanged: (_) {},
      emptyText: emptyText,
      rowActions: rowActions,
      onRowTap: onRowTap,
      showPaging: false,
    );
  }
}
