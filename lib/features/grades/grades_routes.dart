import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'presentation/pages/my_grades_page.dart';

final List<RouteBase> gradesRoutes = [
  GoRoute(
    path: Routes.myGrades,
    builder: (context, state) => const MyGradesPage(),
  ),
];
