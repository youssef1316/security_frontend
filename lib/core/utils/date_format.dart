import 'package:intl/intl.dart';

// A fixed locale: no locale-dependent parsing or names.
const String _locale = 'en_US';

/// The API sends UTC. This shows it in the viewer's local time:
/// `21 Nov 2026, 14:05`.
String formatDateTime(DateTime value) =>
    DateFormat('d MMM yyyy, HH:mm', _locale).format(value.toLocal());

/// The local date only: `21 Nov 2026`.
String formatDate(DateTime value) =>
    DateFormat('d MMM yyyy', _locale).format(value.toLocal());

final RegExp _hasOffset = RegExp(
  r'(Z|[+-]\d{2}(:?\d{2})?)$',
  caseSensitive: false,
);

/// Parses an ISO-8601 date-time from the API into UTC. Text without an offset
/// is read as UTC (never as local time). Throws a `FormatException` when the
/// text is not a date-time.
DateTime parseApiDateTime(String text) {
  final value = text.trim();
  if (!value.contains('T')) {
    throw FormatException('Not an ISO-8601 date-time', text);
  }
  return DateTime.parse(
    _hasOffset.hasMatch(value) ? value : '${value}Z',
  ).toUtc();
}

/// A calendar date without a time or a zone (`yyyy-MM-dd`), for offering start
/// and end dates. It is kept as a UTC midnight so that no time zone can shift
/// the day.
abstract final class DateOnly {
  static final RegExp _pattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// `yyyy-MM-dd` from the year, month and day of [value] as they are (no
  /// time-zone conversion).
  static String format(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  /// Parses `yyyy-MM-dd` to a UTC midnight, or returns null when the text is
  /// not a real date (for example `2026-02-30`).
  static DateTime? tryParse(String text) {
    final match = _pattern.firstMatch(text);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final date = DateTime.utc(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }

  /// Like [tryParse], but throws a `FormatException`.
  static DateTime parse(String text) =>
      tryParse(text) ?? (throw FormatException('Not a yyyy-MM-dd date', text));

  /// The viewer's local calendar day as a date-only value.
  static DateTime fromLocal(DateTime value) {
    final local = value.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }

  /// Shows a date-only value as `21 Nov 2026`.
  static String display(DateTime value) =>
      DateFormat('d MMM yyyy', _locale).format(value);
}
