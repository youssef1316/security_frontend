import '../config/app_config.dart';

/// Client-side checks for early feedback only (guidelines section 13). The
/// server validates everything again. Each method returns an error message,
/// or null when the value is fine.
abstract final class Validators {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _courseCodePattern = RegExp(r'^[A-Z0-9]{2,20}$');
  static final RegExp _academicYearPattern = RegExp(r'^(\d{4})/(\d{2})$');
  static final RegExp _decimalPattern = RegExp(r'^-?\d+(\.\d+)?$');

  static String? required(String? v, [String label = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  /// Not empty after trimming. Same rule as [required], with a "blank" wording
  /// for free-text fields such as titles and feedback.
  static String? notBlankTrimmed(String? v, [String label = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$label cannot be blank' : null;

  static String? email(String? v) {
    if (required(v, 'Email') case final e?) return e;
    if (v!.length > 256) return 'Email is too long';
    return _emailPattern.hasMatch(v) ? null : 'Enter a valid email';
  }

  static String? newPassword(String? v) {
    if (v == null || v.length < 12) return 'At least 12 characters';
    if (!RegExp(r'[A-Z]').hasMatch(v)) return 'Add an uppercase letter';
    if (!RegExp(r'[a-z]').hasMatch(v)) return 'Add a lowercase letter';
    if (!RegExp(r'\d').hasMatch(v)) return 'Add a digit';
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(v)) return 'Add a symbol';
    return null;
  }

  /// A mark from 0 to [max], with at most 2 decimals.
  static String? mark(String? v, {required double max}) {
    final text = v?.trim() ?? '';
    final number = _parseDecimal(text);
    if (number == null) return 'Enter a number';
    if (number < 0 || number > max) {
      return 'Must be between 0 and ${_show(max)}';
    }
    if (_decimals(text) > 2) return 'At most 2 decimal places';
    return null;
  }

  /// The maximum mark of an assignment: above 0, at most 999.99, 2 decimals.
  static String? maxMark(String? v) {
    final text = v?.trim() ?? '';
    final number = _parseDecimal(text);
    if (number == null) return 'Enter a number';
    if (number <= 0 || number > 999.99) {
      return 'Must be above 0 and at most 999.99';
    }
    if (_decimals(text) > 2) return 'At most 2 decimal places';
    return null;
  }

  /// A passing grade: a number from 0 to 100, at most 2 decimals.
  static String? passingGrade(String? v) {
    final text = v?.trim() ?? '';
    final number = _parseDecimal(text);
    if (number == null) return 'Enter a number';
    if (number < 0 || number > 100) return 'Must be between 0 and 100';
    if (_decimals(text) > 2) return 'At most 2 decimal places';
    return null;
  }

  /// The weight of a graded assignment: above 0 and at most 100, at most 2
  /// decimals. [remaining] (the percent still free in the offering) is an
  /// extra upper limit when it is known.
  static String? weightPercent(String? v, {double? remaining}) {
    final text = v?.trim() ?? '';
    final number = _parseDecimal(text);
    if (number == null) return 'Enter a number';
    if (number <= 0 || number > 100) return 'Must be above 0 and at most 100';
    if (_decimals(text) > 2) return 'At most 2 decimal places';
    if (remaining != null && number > remaining + 0.0001) {
      return 'Only ${_show(remaining < 0 ? 0 : remaining)}% is left';
    }
    return null;
  }

  static String? courseCode(String? v) => _courseCodePattern.hasMatch(v ?? '')
      ? null
      : '2-20 uppercase letters or digits';

  static String? credits(String? v) {
    final text = v?.trim() ?? '';
    final n = RegExp(r'^\d+$').hasMatch(text) ? int.tryParse(text) : null;
    return (n == null || n < 1 || n > 120) ? 'Between 1 and 120' : null;
  }

  /// `YYYY/YY` where the second part is the first year plus one (mod 100),
  /// for example `2025/26` or `2099/00`.
  static String? academicYear(String? v) {
    final match = _academicYearPattern.firstMatch(v ?? '');
    if (match == null) return 'Format YYYY/YY, for example 2025/26';
    final start = int.parse(match.group(1)!);
    final end = int.parse(match.group(2)!);
    return end == (start + 1) % 100
        ? null
        : 'The second year must follow the first, for example 2025/26';
  }

  static String? maxLen(String? v, int n) =>
      (v != null && v.length > n) ? 'Max $n characters' : null;

  /// A report window: `from` before `to`, at most 90 days. Both empty is fine
  /// (the server uses the last 7 days). Only one of them is an error.
  static String? dateWindow(DateTime? from, DateTime? to) {
    if (from == null && to == null) return null;
    if (from == null || to == null) return 'Choose both dates, or neither';
    if (!from.isBefore(to)) return 'The start must be before the end';
    if (to.difference(from) > AppConfig.reportMaxWindow) {
      return 'The range can be at most ${AppConfig.reportMaxWindow.inDays} days';
    }
    return null;
  }

  /// Plain decimal text only: no exponent, no `NaN`, no `Infinity`.
  static double? _parseDecimal(String text) =>
      _decimalPattern.hasMatch(text) ? double.tryParse(text) : null;

  static int _decimals(String text) {
    final dot = text.indexOf('.');
    return dot < 0 ? 0 : text.length - dot - 1;
  }

  static String _show(double n) =>
      n == n.truncateToDouble() ? n.toInt().toString() : n.toString();
}
