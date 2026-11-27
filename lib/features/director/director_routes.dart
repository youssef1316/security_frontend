import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/create_course_page.dart';
import 'presentation/pages/create_offering_page.dart';
import 'presentation/pages/directed_offerings_page.dart';
import 'presentation/pages/director_assignments_page.dart';
import 'presentation/pages/offering_staff_page.dart';

/// The Course Director pages (APP_FLOW section 6.3). The submissions page of
/// a Course Director is the shared `/offerings/.../submissions` route.
final List<RouteBase> directorRoutes = [
  GoRoute(
    path: Routes.director,
    builder: (context, state) => const DirectedOfferingsPage(),
  ),
  GoRoute(
    path: Routes.newCourse,
    builder: (context, state) => const CreateCoursePage(),
  ),
  GoRoute(
    path: Routes.newOfferingPattern,
    builder: (context, state) =>
        CreateOfferingPage(courseId: state.pathParameters['courseId']!),
  ),
  GoRoute(
    path: Routes.offeringStaffPattern,
    builder: (context, state) =>
        OfferingStaffPage(offeringId: state.pathParameters['offeringId']!),
  ),
  GoRoute(
    path: Routes.directorAssignmentsPattern,
    builder: (context, state) => DirectorAssignmentsPage(
      offeringId: state.pathParameters['offeringId']!,
    ),
  ),
];
