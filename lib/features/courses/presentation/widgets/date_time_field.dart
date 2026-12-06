import 'package:flutter/material.dart';

import '../../../../core/ui/app_theme.dart';
import '../../../../core/utils/date_format.dart';
import '../../courses_strings.dart';

/// A read-only field that opens the date picker and then the time picker. It
/// shows the local date and time (`21 Nov 2026, 14:05`), and joins a [Form].
///
/// The value is a local [DateTime]; callers send `value.toUtc()` to the API.
/// Like `TextFormField`, [initialValue] is only the starting value. With
/// [clearable] a button clears the choice (the value is then null). A
/// [forceErrorText] (for example a server message) is shown as the error.
class DateTimeField extends FormField<DateTime> {
  DateTimeField({
    super.key,
    required String label,
    super.initialValue,
    super.validator,
    super.forceErrorText,
    super.enabled,
    super.autovalidateMode = AutovalidateMode.onUserInteraction,
    ValueChanged<DateTime?>? onChanged,
    bool clearable = false,
    String? helperText,
    DateTime? firstDate,
    DateTime? lastDate,
  }) : super(
         builder: (state) {
           final value = state.value;

           Future<void> pick() async {
             final context = state.context;
             final first = firstDate ?? DateTime(2000);
             final last = lastDate ?? DateTime(2099, 12, 31, 23, 59);
             var start = value ?? DateTime.now();
             if (start.isBefore(first)) start = first;
             if (start.isAfter(last)) start = last;
             final date = await showDatePicker(
               context: context,
               initialDate: start,
               firstDate: first,
               lastDate: last,
             );
             if (date == null || !context.mounted) return;
             final time = await showTimePicker(
               context: context,
               initialTime: TimeOfDay.fromDateTime(start),
             );
             if (time == null) return;
             final picked = DateTime(
               date.year,
               date.month,
               date.day,
               time.hour,
               time.minute,
             );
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
             value: value == null ? 'No date chosen' : formatDateTime(value),
             excludeSemantics: true,
             onTap: enabled ? pick : null,
             child: InkWell(
               borderRadius: BorderRadius.circular(controlRadius),
               onTap: enabled ? pick : null,
               child: InputDecorator(
                 isEmpty: value == null,
                 decoration: InputDecoration(
                   labelText: label,
                   helperText: helperText,
                   errorText: state.errorText,
                   prefixIcon: const Icon(Icons.event),
                   suffixIcon: clearable && value != null && enabled
                       ? IconButton(
                           tooltip: CoursesStrings.clearDate,
                           icon: const Icon(Icons.clear),
                           onPressed: clear,
                         )
                       : null,
                 ),
                 child: Text(value == null ? '' : formatDateTime(value)),
               ),
             ),
           );
         },
       );
}
