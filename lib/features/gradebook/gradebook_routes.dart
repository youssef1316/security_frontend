import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/gradebook_page.dart';

/// `/offerings/:offeringId/gradebook`. The `offerings` guard prefix lets a
/// student reach the route, but the offering shell shows them a fixed note and
/// the page makes no request.
final List<RouteBase> gradebookRoutes = [
  GoRoute(
    path: Routes.offeringGradebookPattern,
    builder: (context, state) =>
        GradebookPage(offeringId: state.pathParameters['offeringId']!),
  ),
];
