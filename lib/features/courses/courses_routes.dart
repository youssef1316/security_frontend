import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/my_courses_page.dart';
import 'presentation/pages/teaching_offerings_page.dart';
import 'presentation/pages/week_page.dart';
import 'presentation/pages/weeks_page.dart';

/// Offering content: the student and staff landing pages and the weeks.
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
    path: Routes.offeringWeeksPattern,
    builder: (context, state) =>
        WeeksPage(offeringId: state.pathParameters['offeringId']!),
  ),
  GoRoute(
    path: Routes.offeringWeekPattern,
    builder: (context, state) => WeekPage(
      offeringId: state.pathParameters['offeringId']!,
      weekParam: state.pathParameters['week']!,
    ),
  ),
  // The old materials list now lives in the week cards.
  GoRoute(
    path: Routes.offeringMaterialsPattern,
    redirect: (context, state) =>
        Routes.offeringWeeks(state.pathParameters['offeringId']!),
  ),
];
