import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/assignment_detail_page.dart';
import 'presentation/pages/assignments_page.dart';

final List<RouteBase> assignmentsRoutes = [
  GoRoute(
    path: Routes.offeringAssignmentsPattern,
    builder: (context, state) =>
        AssignmentsPage(offeringId: state.pathParameters['offeringId']!),
  ),
  GoRoute(
    path: Routes.assignmentPattern,
    builder: (context, state) => AssignmentDetailPage(
      offeringId: state.pathParameters['offeringId']!,
      assignmentId: state.pathParameters['assignmentId']!,
    ),
  ),
];
