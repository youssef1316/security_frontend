import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/account/account_routes.dart';
import '../../features/admin/admin_routes.dart';
import '../../features/announcements/announcements_routes.dart';
import '../../features/assignments/assignments_routes.dart';
import '../../features/auth/auth_routes.dart';
import '../../features/courses/courses_routes.dart';
import '../../features/director/director_routes.dart';
import '../../features/gradebook/gradebook_routes.dart';
import '../../features/grades/grades_routes.dart';
import '../../features/guidance/guidance_routes.dart';
import '../../features/security/security_routes.dart';
import '../../features/students_admin/students_admin_routes.dart';
import '../../features/submissions/submissions_routes.dart';
import '../auth/session_controller.dart';
import '../ui/pages/not_found_page.dart';
import 'core_routes.dart';
import 'role_guard.dart';
import 'routes.dart';

part 'app_router.g.dart';

/// The one router of a scope. It is rebuilt with the scope after a logout.
/// Every route of APP_FLOW section 6.3 is registered here, through one list
/// per feature.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionControllerProvider, (previous, next) => refresh.value++);
  final router = GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) =>
        roleRedirect(ref.read(sessionControllerProvider), state.uri),
    routes: [
      ...coreRoutes,
      ...authRoutes,
      ...accountRoutes,
      ...announcementsRoutes,
      ...guidanceRoutes,
      ...coursesRoutes,
      ...assignmentsRoutes,
      ...submissionsRoutes,
      ...gradesRoutes,
      ...gradebookRoutes,
      ...directorRoutes,
      ...studentsAdminRoutes,
      ...adminRoutes,
      ...securityRoutes,
    ],
    errorBuilder: (context, state) => const NotFoundPage(),
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
}
