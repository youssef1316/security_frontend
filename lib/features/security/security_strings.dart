import '../../core/error/failure.dart';
import '../../core/error/failure_messages.dart';
import 'domain/entities/report_queries.dart';

/// Fixed texts of the security reports. None of them comes from the server:
/// not even a field error (a server `400` is mapped to one of these).
abstract final class SecurityStrings {
  // Page titles (the same as the menu entries)
  static const String incidentsTitle = 'Incidents';
  static const String loginAttemptsTitle = 'Login attempts';
  static const String auditLogsTitle = 'Audit log';
  static const String accessReportTitle = 'Access report';

  static const String auditNote =
      'Viewing reports is recorded in the audit log.';

  // Filters
  static const String dateRangeLabel = 'Date range';
  static const String dateRangeHelp =
      'Both days are included. Leave it empty for the last 7 days. Days are '
      'counted in UTC. At most 90 days.';
  static const String apply = 'Apply';
  static const String clear = 'Clear';
  static const String typeLabel = 'Type';
  static const String allTypes = 'All types';
  static const String userIdLabel = 'User ID';
  static const String ipLabel = 'IP address';
  static const String emailContainsLabel = 'Email contains';
  static const String outcomeLabel = 'Result';
  static const String allOutcomes = 'All';
  static const String actionLabel = 'Action';
  static const String entityTypeLabel = 'Entity type';

  // Local field errors
  static const String badUserId =
      'Enter a user ID like 123e4567-e89b-12d3-a456-426614174000.';
  static const String badIp =
      'Enter an IPv4 or IPv6 address, for example 192.168.0.1.';
  static const String tokenTooLong = 'Use at most 64 characters.';
  static const String tokenChars =
      'Use letters, digits, dot, underscore and hyphen only.';
  static const String emailTooLong = 'Use at most 256 characters.';
  static const String emailChars = 'Do not use control characters.';

  // Server field errors (fixed text for each field)
  static const String serverRange =
      'The server did not accept this date range. Choose at most 90 days.';
  static const String serverType = 'The server did not accept this type.';
  static const String serverUserId = 'The server did not accept this user ID.';
  static const String serverIp = 'The server did not accept this IP address.';
  static const String serverEmail = 'The server did not accept this email.';
  static const String serverOutcome = 'The server did not accept this result.';
  static const String serverToken = 'The server did not accept this value.';

  /// Page times page size is past 10 000.
  static const String depthExceeded =
      'Narrow the date range or filters to see older rows.';
  static const String userNotFound = 'No user was found for this user ID.';

  // Tables
  static const String noIncidents = 'No incidents in this period.';
  static const String noLoginAttempts = 'No login attempts in this period.';
  static const String noAuditRows = 'No audit rows in this period.';
  static const String noAccessUsers = 'No users in this report.';
  static const String none = '–';
  static const String details = 'Details';
  static const String success = 'Success';
  static const String failed = 'Failed';
  static const String unknownType = 'Unknown type';

  // Audit details dialog
  static const String detailsTitle = 'Audit entry details';
  static const String oldValues = 'Old values';
  static const String newValues = 'New values';
  static const String noValues = 'No values recorded.';
  static const String close = 'Close';

  // Access report
  static const String downloadCsv = 'Download CSV';
  static const String csvNote =
      'The CSV uses the same dates and user as the table. An export of '
      'more than 50 000 lines is refused, and the browser download then '
      'fails: the app cannot read the error of a download.';
  static const String rolesTitle = 'Roles in this period';
  static const String noRoles = 'No roles in this period.';
  static const String sessionsTitle = 'Sessions';
  static const String loginsTitle = 'Login attempts';
  static const String actionsTitle = 'Privileged actions';
  static const String accessDeniedLabel = 'Access denied';
  static const String noSessions = 'No sessions in this period.';
  static const String noLogins = 'No login attempts in this period.';
  static const String noActions = 'No privileged actions in this period.';
  static const String current = 'Current';
  static const String ended = 'Ended';
  static const String active = 'Active';
  static const String deactivated = 'Deactivated';
  static const String unknownRole = 'Unknown role';
  static const String globalScope = 'All courses (global)';
  static const String courseScope = 'Course';
  static const String downloadFailed = 'The download could not be started.';

  static String sessionsSummary(int total, int shown) => total > shown
      ? '$total sessions in this period (newest $shown shown)'
      : '$total ${total == 1 ? 'session' : 'sessions'} in this period';

  static String loginsSummary(int succeeded, int failed, int shown) {
    final total = succeeded + failed;
    final base = '$succeeded succeeded, $failed failed';
    return total > shown ? '$base (newest $shown shown)' : base;
  }

  static String actionsSummary(int total, int shown) => total > shown
      ? '$total actions in this period (newest $shown shown)'
      : '$total ${total == 1 ? 'action' : 'actions'} in this period';

  static String userHeader(String name, String email) => '$name · $email';
}

/// The fixed label of an incident type.
String incidentTypeLabel(IncidentType? type) => switch (type) {
  IncidentType.failedLoginBurstIp => 'Failed logins from one IP',
  IncidentType.failedLoginBurstEmail => 'Failed logins for one email',
  IncidentType.lockout => 'Account lockout',
  IncidentType.accessDenied => 'Access denied',
  IncidentType.uploadRejected => 'Upload rejected',
  IncidentType.unusualSessionIps => 'Sessions from several IPs',
  null => SecurityStrings.unknownType,
};

String loginOutcomeLabel(LoginOutcome? outcome) => switch (outcome) {
  null => SecurityStrings.allOutcomes,
  LoginOutcome.success => SecurityStrings.success,
  LoginOutcome.failure => 'Failure',
};

/// The message for a failed report call (never server text).
String securityMessage(Failure failure) {
  switch (failure) {
    case ValidationFailure(:final fieldErrors):
      if (fieldErrors.keys.any((k) => k.toLowerCase().startsWith('page'))) {
        return SecurityStrings.depthExceeded;
      }
    case NotFoundFailure():
      return SecurityStrings.userNotFound;
    default:
  }
  return failure.userMessage;
}
