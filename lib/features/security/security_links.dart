import '../../core/routing/routes.dart';
import 'domain/security_rules.dart';

/// The access report of one user: `/admin/reports/access?userId=<id>`. Built
/// with `Uri`, so the id is encoded.
String accessReportLinkFor(String userId) => Uri(
  path: Routes.accessReport,
  queryParameters: {'userId': userId},
).toString();

/// The `userId` of the route query, or null when it is missing or not a UUID
/// (an invalid one is ignored).
String? validRouteUserId(String? raw) {
  final text = raw?.trim();
  if (text == null || !isUuid(text)) return null;
  return text;
}
