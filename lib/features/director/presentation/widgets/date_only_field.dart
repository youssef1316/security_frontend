import 'package:flutter/material.dart';

import '../../../../core/utils/date_format.dart';
import '../../director_strings.dart';

/// A read-only field that opens the date picker and holds a calendar date
/// (`DateOnly`: a UTC midnight, so no time zone can shift the day). It shows
/// `21 Nov 2026` and joins a [Form]. Like `TextFormField`, [initialValue] is
/// only the starting value. A [forceErrorText] (for example a server message)
/// is shown as the error.
class DateOnlyField extends FormField<DateTime> {
  DateOnlyField({
    super.key,
    required String label,
    super.initialValue,
    super.validator,
    super.forceErrorText,
    super.enabled,
    super.autovalidateMode = AutovalidateMode.onUserInteraction,
    ValueChanged<DateTime?>? onChanged,
    DateTime? firstDate,
    DateTime? lastDate,
  }) : super(
         builder: (state) {
           final value = state.value;

           Future<void> pick() async {
             final first = firstDate ?? DateTime(2000);
             final last = lastDate ?? DateTime(2100, 12, 31);
             var start = value == null
                 ? DateTime.now()
                 : DateTime(value.year, value.month, value.day);
             if (start.isBefore(first)) start = first;
             if (start.isAfter(last)) start = last;
             final picked = await showDatePicker(
               context: state.context,
               initialDate: start,
               firstDate: first,
               lastDate: last,
             );
             if (picked == null) return;
             final date = DateTime.utc(picked.year, picked.month, picked.day);
             state.didChange(date);
             onChanged?.call(date);
           }

           return Semantics(
             button: true,
             label: label,
             value: value == null
                 ? DirectorStrings.noDate
                 : DateOnly.display(value),
             excludeSemantics: true,
             onTap: enabled ? pick : null,
             child: InkWell(
               borderRadius: BorderRadius.circular(4),
               onTap: enabled ? pick : null,
               child: InputDecorator(
                 isEmpty: value == null,
                 decoration: InputDecoration(
                   labelText: label,
                   errorText: state.errorText,
                   prefixIcon: const Icon(Icons.event),
                 ),
                 child: Text(value == null ? '' : DateOnly.display(value)),
               ),
             ),
           );
         },
       );
}
