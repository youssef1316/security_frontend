import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/assignment_submissions_page.dart';
import 'presentation/pages/my_submissions_page.dart';

final List<RouteBase> submissionsRoutes = [
  GoRoute(
    path: Routes.mySubmissions,
    builder: (context, state) => const MySubmissionsPage(),
  ),
  GoRoute(
    path: Routes.assignmentSubmissionsPattern,
    builder: (context, state) => AssignmentSubmissionsPage(
      offeringId: state.pathParameters['offeringId']!,
      assignmentId: state.pathParameters['assignmentId']!,
    ),
  ),
];
