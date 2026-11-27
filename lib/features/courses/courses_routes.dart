import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/materials_page.dart';
import 'presentation/pages/my_courses_page.dart';
import 'presentation/pages/teaching_offerings_page.dart';

/// Offering content: the student and staff landing pages and the materials.
final List<RouteBase> coursesRoutes = [
  GoRoute(
    path: Routes.myCourses,
    builder: (context, state) => const MyCoursesPage(),
  ),
  GoRoute(
    path: Routes.teaching,
    builder: (context, state) => const TeachingOfferingsPage(),
  ),
  GoRoute(
    path: Routes.offeringMaterialsPattern,
    builder: (context, state) =>
        MaterialsPage(offeringId: state.pathParameters['offeringId']!),
  ),
];
