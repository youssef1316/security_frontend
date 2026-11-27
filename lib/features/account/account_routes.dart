import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/account_page.dart';

final List<RouteBase> accountRoutes = [
  GoRoute(
    path: Routes.account,
    builder: (context, state) => const AccountPage(),
  ),
];
