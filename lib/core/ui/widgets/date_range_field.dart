import 'package:flutter/material.dart';

import '../../utils/date_format.dart';
import '../../validation/validators.dart';
import '../app_theme.dart';

/// A read-only field that opens the date range picker. It shows
/// `21 Nov 2026 – 28 Nov 2026`, has a clear button and joins a [Form].
///
/// Like `TextFormField`, the value is only the starting [initialValue]; after
/// that the field holds the choice and reports it through [onChanged]
/// (null when cleared). With [validateWindow] the range is checked with
/// `Validators.dateWindow` (start before end, at most 90 days).
class DateRangeField extends StatelessWidget {
  const DateRangeField({
    super.key,
    this.label = 'Date range',
    this.initialValue,
    this.onChanged,
    this.validateWindow = false,
    this.firstDate,
    this.lastDate,
  });

  final String label;
  final DateTimeRange? initialValue;
  final ValueChanged<DateTimeRange?>? onChanged;
  final bool validateWindow;
  final DateTime? firstDate;
  final DateTime? lastDate;

  @override
  Widget build(BuildContext context) {
    return FormField<DateTimeRange?>(
      initialValue: initialValue,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: validateWindow
          ? (range) => Validators.dateWindow(range?.start, range?.end)
          : null,
      builder: (state) {
        final range = state.value;

        Future<void> pick() async {
          final now = DateTime.now();
          final picked = await showDateRangePicker(
            context: state.context,
            firstDate: firstDate ?? DateTime(now.year - 5),
            lastDate: lastDate ?? DateTime(now.year + 2, 12, 31),
            initialDateRange: range,
          );
          if (picked == null) return;
          state.didChange(picked);
          onChanged?.call(picked);
        }

        void clear() {
          state.didChange(null);
          onChanged?.call(null);
        }

        return Semantics(
          button: true,
          label: label,
          value: range == null
              ? 'No dates chosen'
              : '${formatDate(range.start)} to ${formatDate(range.end)}',
          excludeSemantics: true,
          onTap: pick,
          child: InkWell(
            borderRadius: BorderRadius.circular(controlRadius),
            onTap: pick,
            child: InputDecorator(
              isEmpty: range == null,
              decoration: InputDecoration(
                labelText: label,
                errorText: state.errorText,
                prefixIcon: const Icon(Icons.date_range),
                suffixIcon: range == null
                    ? null
                    : IconButton(
                        tooltip: 'Clear dates',
                        icon: const Icon(Icons.clear),
                        onPressed: clear,
                      ),
              ),
              child: Text(
                range == null
                    ? ''
                    : '${formatDate(range.start)} – ${formatDate(range.end)}',
              ),
            ),
          ),
        );
      },
    );
  }
}
