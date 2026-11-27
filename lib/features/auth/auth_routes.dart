import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/change_password_page.dart';
import 'presentation/pages/login_page.dart';

final List<RouteBase> authRoutes = [
  GoRoute(path: Routes.login, builder: (context, state) => const LoginPage()),
  GoRoute(
    path: Routes.changePassword,
    builder: (context, state) => const ChangePasswordPage(),
  ),
];
