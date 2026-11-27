import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/security_guidance_page.dart';

final List<RouteBase> guidanceRoutes = [
  GoRoute(
    path: Routes.guidance,
    builder: (context, state) => const SecurityGuidancePage(),
  ),
];
