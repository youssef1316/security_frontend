import 'package:flutter/widgets.dart' show ValueKey;
import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/access_report_page.dart';
import 'presentation/pages/audit_logs_page.dart';
import 'presentation/pages/incidents_page.dart';
import 'presentation/pages/login_attempts_page.dart';
import 'security_links.dart';

/// The System Admin security reports (APP_FLOW section 8.6). None of them
/// shows a grade value or course content.
final List<RouteBase> securityRoutes = [
  GoRoute(
    path: Routes.incidents,
    builder: (context, state) => const IncidentsPage(),
  ),
  GoRoute(
    path: Routes.loginAttempts,
    builder: (context, state) => const LoginAttemptsPage(),
  ),
  GoRoute(
    path: Routes.auditLogs,
    builder: (context, state) => const AuditLogsPage(),
  ),
  GoRoute(
    path: Routes.accessReport,
    builder: (context, state) {
      final userId = validRouteUserId(state.uri.queryParameters['userId']);
      return AccessReportPage(key: ValueKey(userId), initialUserId: userId);
    },
  ),
];
