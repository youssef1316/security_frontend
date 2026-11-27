import 'report_span.dart';

/// The kinds of incident (backend `IncidentTypes`).
enum IncidentType {
  failedLoginBurstIp('failed_login_burst_ip'),
  failedLoginBurstEmail('failed_login_burst_email'),
  lockout('lockout'),
  accessDenied('access_denied'),
  uploadRejected('upload_rejected'),
  unusualSessionIps('unusual_session_ips');

  const IncidentType(this.apiName);

  final String apiName;

  /// An unknown type is null, never guessed.
  static IncidentType? fromApi(String? s) =>
      IncidentType.values.where((t) => t.apiName == s).firstOrNull;
}

/// The values of the login-attempts `outcome` filter.
enum LoginOutcome {
  success('success'),
  failure('failure');

  const LoginOutcome(this.apiName);

  final String apiName;
}

/// The filters of the incidents report. A null value is not sent.
class IncidentQuery {
  const IncidentQuery({this.span, this.type, this.userId, this.ip});

  final ReportSpan? span;
  final IncidentType? type;
  final String? userId;
  final String? ip;
}

class LoginAttemptQuery {
  const LoginAttemptQuery({this.span, this.email, this.ip, this.outcome});

  final ReportSpan? span;
  final String? email;
  final String? ip;
  final LoginOutcome? outcome;
}

class AuditQuery {
  const AuditQuery({
    this.span,
    this.action,
    this.userId,
    this.entityType,
    this.ip,
  });

  final ReportSpan? span;
  final String? action;
  final String? userId;
  final String? entityType;
  final String? ip;
}

class AccessQuery {
  const AccessQuery({this.span, this.userId});

  final ReportSpan? span;
  final String? userId;
}
