import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/global_announcements_admin_page.dart';
import 'presentation/pages/user_detail_page.dart';
import 'presentation/pages/users_page.dart';

/// The System Admin pages for users and global announcements (APP_FLOW
/// section 6.3). None of them shows course content or grade values.
final List<RouteBase> adminRoutes = [
  GoRoute(path: Routes.users, builder: (context, state) => const UsersPage()),
  GoRoute(
    path: Routes.userPattern,
    builder: (context, state) =>
        UserDetailPage(userId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: Routes.adminAnnouncements,
    builder: (context, state) => const GlobalAnnouncementsAdminPage(),
  ),
];
