import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/assignment_detail_page.dart';

final List<RouteBase> assignmentsRoutes = [
  // The old assignments list now lives in the week cards.
  GoRoute(
    path: Routes.offeringAssignmentsPattern,
    redirect: (context, state) =>
        Routes.offeringWeeks(state.pathParameters['offeringId']!),
  ),
  GoRoute(
    path: Routes.assignmentPattern,
    builder: (context, state) => AssignmentDetailPage(
      offeringId: state.pathParameters['offeringId']!,
      assignmentId: state.pathParameters['assignmentId']!,
    ),
  ),
];
