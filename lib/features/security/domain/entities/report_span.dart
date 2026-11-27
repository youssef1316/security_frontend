import 'package:flutter/foundation.dart';

/// The days a report covers, as the user picks them: both days are INCLUDED.
/// The server window is `[from, toExclusive)`, so [toExclusive] is the day
/// after [end]. All values are UTC dates without a time.
@immutable
class ReportSpan {
  const ReportSpan({required this.start, required this.end});

  /// Takes the calendar day (year, month, day) of each value as it is, with
  /// no time-zone conversion.
  factory ReportSpan.ofDays(DateTime start, DateTime end) => ReportSpan(
    start: DateTime.utc(start.year, start.month, start.day),
    end: DateTime.utc(end.year, end.month, end.day),
  );

  final DateTime start;
  final DateTime end;

  /// Inclusive start (UTC midnight).
  DateTime get from => start;

  /// Exclusive end: UTC midnight of the day after [end].
  DateTime get toExclusive => DateTime.utc(end.year, end.month, end.day + 1);

  @override
  bool operator ==(Object other) =>
      other is ReportSpan && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
