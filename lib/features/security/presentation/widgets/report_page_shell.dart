import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../security_strings.dart';

/// The frame of a report page: the title, the audit note, the filter bar, an
/// optional paging notice and the body.
class ReportPageShell extends StatelessWidget {
  const ReportPageShell({
    super.key,
    required this.title,
    required this.filterBar,
    required this.body,
    this.notice,
    this.extras = const [],
  });

  final String title;
  final Widget filterBar;
  final Widget body;

  /// A fixed message about paging.
  final String? notice;

  /// Widgets between the filter bar and the body (for example the CSV button).
  final List<Widget> extras;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RoleScaffold(
      title: title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.headlineSmall),
          ),
          const SizedBox(height: 4),
          Text(SecurityStrings.auditNote, style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),
          filterBar,
          ...extras,
          if (notice != null) ...[
            const SizedBox(height: 12),
            ErrorText(notice!),
          ],
          const SizedBox(height: 16),
          body,
        ],
      ),
    );
  }
}

/// Loading, error and data of a report. A failure shows a fixed message from
/// `securityMessage`. A `400` and a `404` have no retry button: asking again
/// gives the same answer.
class ReportBody<T> extends StatelessWidget {
  const ReportBody({
    super.key,
    required this.value,
    required this.onRetry,
    required this.data,
  });

  final AsyncValue<Paged<T>> value;
  final VoidCallback onRetry;
  final Widget Function(Paged<T> page) data;

  @override
  Widget build(BuildContext context) {
    final error = value.error;
    if (value.hasError &&
        (error is ValidationFailure || error is NotFoundFailure)) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: ErrorText(securityMessage(error! as Failure)),
      );
    }
    return AsyncValueView<Paged<T>>(value: value, onRetry: onRetry, data: data);
  }
}
