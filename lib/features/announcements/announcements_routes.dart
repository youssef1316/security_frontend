import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/global_announcements_page.dart';
import 'presentation/pages/offering_announcements_page.dart';

final List<RouteBase> announcementsRoutes = [
  GoRoute(
    path: Routes.announcements,
    builder: (context, state) => const GlobalAnnouncementsPage(),
  ),
  GoRoute(
    path: Routes.offeringAnnouncementsPattern,
    builder: (context, state) => OfferingAnnouncementsPage(
      offeringId: state.pathParameters['offeringId']!,
    ),
  ),
];
