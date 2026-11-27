import 'dart:convert';

/// The parts of an `application/problem+json` body the client uses.
///
/// `title` and `detail` are deliberately not kept: they are server text and
/// must never reach the UI.
final class ProblemDetails {
  const ProblemDetails({
    this.status,
    this.code,
    this.errors = const {},
    this.correlationId,
  });

  final int? status;
  final String? code;

  /// Field errors with camelCase keys, for example `newPassword`.
  final Map<String, List<String>> errors;
  final String? correlationId;

  static const _knownKeys = {
    'type',
    'title',
    'status',
    'detail',
    'instance',
    'code',
    'errors',
    'correlationId',
    'traceId',
  };

  static final RegExp _safeId = RegExp(r'^[A-Za-z0-9._:\-]{1,64}$');

  /// A tolerant parser. [body] may be a `Map`, a JSON `String`, or anything
  /// else. Any other shape (null, empty, garbage, a list, a map with none of
  /// the problem+json keys) gives null.
  static ProblemDetails? tryParse(Object? body) {
    Object? value = body;
    if (value is String) {
      final text = value.trim();
      if (text.isEmpty) return null;
      try {
        value = jsonDecode(text);
      } on FormatException {
        return null;
      }
    }
    if (value is! Map) return null;
    final map = <String, Object?>{
      for (final entry in value.entries)
        if (entry.key is String) entry.key as String: entry.value,
    };
    if (!map.keys.any(_knownKeys.contains)) return null;

    final status = map['status'];
    final code = map['code'];
    return ProblemDetails(
      status: status is int ? status : null,
      code: code is String && code.isNotEmpty && code.length <= 100
          ? code
          : null,
      errors: _parseErrors(map['errors']),
      correlationId: sanitizeCorrelationId(map['correlationId']),
    );
  }

  /// Keeps a correlation id only when it is short and made of safe characters.
  static String? sanitizeCorrelationId(Object? value) {
    if (value is! String) return null;
    return _safeId.hasMatch(value) ? value : null;
  }

  static Map<String, List<String>> _parseErrors(Object? raw) {
    if (raw is! Map) return const {};
    final result = <String, List<String>>{};
    for (final entry in raw.entries) {
      final key = entry.key;
      if (key is! String || key.isEmpty) continue;
      final value = entry.value;
      final messages = <String>[
        if (value is String) value,
        if (value is List)
          for (final item in value)
            if (item is String) item,
      ];
      if (messages.isEmpty) continue;
      (result[_camelCase(key)] ??= <String>[]).addAll(messages);
    }
    return result;
  }

  static String _camelCase(String key) =>
      key[0].toLowerCase() + key.substring(1);
}
