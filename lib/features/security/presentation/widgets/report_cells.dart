import 'package:flutter/material.dart';

import '../../security_strings.dart';

/// A table cell with server text: plain, wrapped, never interpreted.
Widget textCell(String? value, {double maxWidth = 240}) => ConstrainedBox(
  constraints: BoxConstraints(maxWidth: maxWidth),
  child: Text(value == null || value.isEmpty ? SecurityStrings.none : value),
);

/// A cell the admin can select and copy (ids), still plain text.
Widget selectableCell(String? value, {double maxWidth = 240}) => ConstrainedBox(
  constraints: BoxConstraints(maxWidth: maxWidth),
  child: SelectableText(
    value == null || value.isEmpty ? SecurityStrings.none : value,
  ),
);
