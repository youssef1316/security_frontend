import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/date_range_field.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../domain/entities/report_span.dart';
import '../../security_strings.dart';

/// The date range and the "Apply" / "Clear" part of a report page, shared by
/// all four. Page-specific filters come in [fields]. A page keeps the picked
/// range in a [ReportFormMixin].
class ReportFilterBar extends StatelessWidget {
  const ReportFilterBar({
    super.key,
    required this.generation,
    required this.onRangeChanged,
    required this.fields,
    required this.onApply,
    required this.onClear,
    this.rangeError,
  });

  /// A new value resets the date field (after Clear).
  final int generation;
  final ValueChanged<DateTimeRange?> onRangeChanged;
  final List<Widget> fields;
  final VoidCallback onApply;
  final VoidCallback onClear;

  /// A problem with the range (local or from the server), shown under it.
  final String? rangeError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final width = math.min(320.0, constraints.maxWidth);
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.start,
                  children: [
                    SizedBox(
                      width: width,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DateRangeField(
                            key: ValueKey('range-$generation'),
                            label: SecurityStrings.dateRangeLabel,
                            lastDate: DateTime.now(),
                            onChanged: onRangeChanged,
                          ),
                          const SizedBox(height: 6),
                          if (rangeError != null)
                            ErrorText(rangeError!)
                          else
                            Text(
                              SecurityStrings.dateRangeHelp,
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    for (final field in fields)
                      SizedBox(width: width, child: field),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: onApply,
                  child: const Text(SecurityStrings.apply),
                ),
                OutlinedButton(
                  onPressed: onClear,
                  child: const Text(SecurityStrings.clear),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The part of a report page's form every page needs: the picked range and
/// a counter that resets the date field.
mixin ReportFormMixin<T extends StatefulWidget> on State<T> {
  DateTimeRange? _range;
  int formGeneration = 0;

  /// The picked days, or null when none (the server then uses the last 7).
  ReportSpan? get span {
    final range = _range;
    return range == null ? null : ReportSpan.ofDays(range.start, range.end);
  }

  void onRangeChanged(DateTimeRange? range) => _range = range;

  /// Forgets the range and resets the date field. Call inside `setState`.
  void resetRange() {
    _range = null;
    formGeneration++;
  }
}
