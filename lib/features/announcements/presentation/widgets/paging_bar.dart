import 'package:flutter/material.dart';

import '../../../../core/network/paged.dart';

/// Previous and next buttons with "Page 1 of 3". Hidden for a single page.
class PagingBar extends StatelessWidget {
  const PagingBar({
    super.key,
    required this.page,
    required this.onPageChanged,
    this.busy = false,
  });

  final Paged<dynamic> page;
  final ValueChanged<int> onPageChanged;

  /// True while a page loads: the buttons wait.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    if (page.totalPages <= 1) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Previous page',
          onPressed: page.hasPrevious && !busy
              ? () => onPageChanged(page.page - 1)
              : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Flexible(
          child: Text(
            'Page ${page.page} of ${page.totalPages}',
            textAlign: TextAlign.center,
          ),
        ),
        IconButton(
          tooltip: 'Next page',
          onPressed: page.hasNext && !busy
              ? () => onPageChanged(page.page + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
