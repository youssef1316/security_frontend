import 'package:go_router/go_router.dart';

import '../ui/pages/forbidden_page.dart';
import '../ui/pages/splash_page.dart';
import 'routes.dart';

/// `/` (the guard always redirects it once the session is known) and `/403`.
final List<RouteBase> coreRoutes = [
  GoRoute(path: Routes.home, builder: (context, state) => const SplashPage()),
  GoRoute(
    path: Routes.forbidden,
    builder: (context, state) => const ForbiddenPage(),
  ),
];
