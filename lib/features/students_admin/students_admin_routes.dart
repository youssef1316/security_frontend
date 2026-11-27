import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/offering_enrolments_page.dart';
import 'presentation/pages/students_admin_offerings_page.dart';

/// The Students Admin pages (APP_FLOW section 6.3). Neither page links to
/// course content, submissions or grades.
final List<RouteBase> studentsAdminRoutes = [
  GoRoute(
    path: Routes.enrolments,
    builder: (context, state) => const StudentsAdminOfferingsPage(),
  ),
  GoRoute(
    path: Routes.offeringEnrolmentsPattern,
    builder: (context, state) =>
        OfferingEnrolmentsPage(offeringId: state.pathParameters['offeringId']!),
  ),
];
