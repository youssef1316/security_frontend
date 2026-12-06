import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import '../admin/domain/accounts_scope.dart';
import '../admin/presentation/pages/user_detail_page.dart';
import '../admin/presentation/pages/users_page.dart';
import 'presentation/pages/offering_enrolments_page.dart';
import 'presentation/pages/students_admin_offerings_page.dart';

/// The Students Admin pages (APP_FLOW section 6.3): the offerings and their
/// enrolments, and the student accounts (the System Admin's user screens run
/// on the student-account routes). None of them links to course content,
/// submissions or grades.
final List<RouteBase> studentsAdminRoutes = [
  GoRoute(
    path: Routes.enrolments,
    builder: (context, state) => const StudentsAdminOfferingsPage(),
  ),
  GoRoute(
    path: Routes.studentAccounts,
    builder: (context, state) => const UsersPage(scope: AccountsScope.students),
  ),
  GoRoute(
    path: Routes.studentAccountPattern,
    builder: (context, state) => UserDetailPage(
      userId: state.pathParameters['id']!,
      scope: AccountsScope.students,
    ),
  ),
  GoRoute(
    path: Routes.offeringEnrolmentsPattern,
    builder: (context, state) =>
        OfferingEnrolmentsPage(offeringId: state.pathParameters['offeringId']!),
  ),
];
