import 'package:flutter/foundation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/validation/validators.dart';
import '../../domain/entities/report_span.dart';
import '../../domain/security_rules.dart';
import '../../security_strings.dart';

/// The keys of [ReportFilterState.errors] (one per filter field).
abstract final class FilterField {
  static const String range = 'range';
  static const String type = 'type';
  static const String userId = 'userId';
  static const String ip = 'ip';
  static const String email = 'email';
  static const String outcome = 'outcome';
  static const String action = 'action';
  static const String entityType = 'entityType';
}

/// The filters a report is loaded with, and the problems found when the user
/// pressed Apply. [revision] grows with every Apply and Clear, so the list
/// loads again (page 1) even when the filters did not change.
@immutable
class ReportFilterState<Q> {
  const ReportFilterState({
    required this.query,
    this.revision = 0,
    this.errors = const {},
    this.notice,
  });

  /// The filters of the data on screen.
  final Q query;
  final int revision;

  /// Local errors by [FilterField]. A problem here means no request was sent.
  final Map<String, String> errors;

  /// A fixed message about paging (the 10 000 row limit).
  final String? notice;

  ReportFilterState<Q> withErrors(Map<String, String> errors) =>
      ReportFilterState<Q>(
        query: query,
        revision: revision,
        errors: Map.unmodifiable(errors),
      );

  ReportFilterState<Q> applied(Q next) =>
      ReportFilterState<Q>(query: next, revision: revision + 1);

  ReportFilterState<Q> withNotice(String? text) => ReportFilterState<Q>(
    query: query,
    revision: revision,
    errors: errors,
    notice: text,
  );
}

/// A trimmed value, or null when it is empty (empty values are not sent).
String? cleanText(String raw) {
  final text = raw.trim();
  return text.isEmpty ? null : text;
}

/// Checks the window, the user id and the IP. Values are already trimmed and
/// null when empty. Returns the problems by [FilterField] (empty when fine).
Map<String, String> checkCommonFilters({
  ReportSpan? span,
  String? userId,
  String? ip,
}) {
  final errors = <String, String>{};
  if (span != null) {
    final problem = Validators.dateWindow(span.from, span.toExclusive);
    if (problem != null) errors[FilterField.range] = problem;
  }
  if (userId != null && !isUuid(userId)) {
    errors[FilterField.userId] = SecurityStrings.badUserId;
  }
  if (ip != null && !isIpAddress(ip)) {
    errors[FilterField.ip] = SecurityStrings.badIp;
  }
  return errors;
}

/// The message for a name filter (`action`, `entityType`), or null.
String? tokenProblemMessage(String? text) {
  if (text == null) return null;
  return switch (checkToken(text)) {
    null => null,
    FilterTextProblem.tooLong => SecurityStrings.tokenTooLong,
    FilterTextProblem.badCharacters => SecurityStrings.tokenChars,
  };
}

String? emailProblemMessage(String? text) {
  if (text == null) return null;
  return switch (checkEmailPart(text)) {
    null => null,
    FilterTextProblem.tooLong => SecurityStrings.emailTooLong,
    FilterTextProblem.badCharacters => SecurityStrings.emailChars,
  };
}

/// The field errors of a server `400`, as fixed texts by [FilterField]. The
/// server's own words are never used.
Map<String, String> serverFieldErrors(Object? error) {
  if (error is! ValidationFailure) return const {};
  final errors = <String, String>{};
  for (final key in error.fieldErrors.keys) {
    switch (key.toLowerCase()) {
      case 'from' || 'to':
        errors[FilterField.range] = SecurityStrings.serverRange;
      case 'type':
        errors[FilterField.type] = SecurityStrings.serverType;
      case 'userid':
        errors[FilterField.userId] = SecurityStrings.serverUserId;
      case 'ip':
        errors[FilterField.ip] = SecurityStrings.serverIp;
      case 'email':
        errors[FilterField.email] = SecurityStrings.serverEmail;
      case 'outcome':
        errors[FilterField.outcome] = SecurityStrings.serverOutcome;
      case 'action':
        errors[FilterField.action] = SecurityStrings.serverToken;
      case 'entitytype':
        errors[FilterField.entityType] = SecurityStrings.serverToken;
    }
  }
  return errors;
}
