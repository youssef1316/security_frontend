import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/network/paged.dart';
import 'package:frontend/core/ui/app_theme.dart';
import 'package:frontend/features/announcements/announcements_providers.dart';
import 'package:frontend/features/announcements/announcements_routes.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:frontend/features/students_admin/domain/entities/admin_offering.dart';
import 'package:frontend/features/students_admin/domain/entities/enrolment.dart';
import 'package:frontend/features/students_admin/domain/entities/enrolment_status.dart';
import 'package:frontend/features/students_admin/domain/entities/student_lookup_entry.dart';
import 'package:frontend/features/students_admin/domain/repositories/students_admin_repository.dart';
import 'package:frontend/features/students_admin/students_admin_providers.dart';
import 'package:frontend/features/students_admin/students_admin_routes.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/support.dart';
import '../../support/fakes.dart';
import '../../support/harness.dart';
import '../student_support.dart' show slice;

// ---------------------------------------------------------------- builders

AdminOffering adminOffering(
  String id, {
  String code = 'CS101',
  String title = 'Intro to Security',
  String year = '2026/27',
  String term = 'Term 1',
}) => AdminOffering(
  id: id,
  courseCode: code,
  courseTitle: title,
  academicYear: year,
  term: term,
);

Enrolment enrolment(
  String id, {
  String offeringId = 'o1',
  String? studentId,
  String name = 'Alice Student',
  String? universityId = 'U1001',
  EnrolmentStatus status = EnrolmentStatus.active,
  DateTime? enrolledAt,
}) => Enrolment(
  id: id,
  offeringId: offeringId,
  studentId: studentId ?? 's-$id',
  fullName: name,
  universityId: universityId,
  status: status,
  enrolledAt: enrolledAt ?? DateTime.utc(2026, 9, 3, 10, 30),
);

StudentLookupEntry lookup(
  String id, {
  String name = 'Pat Person',
  String? universityId = 'P100',
}) => StudentLookupEntry(id: id, fullName: name, universityId: universityId);

// -------------------------------------------------------------------- fake

class EnrolmentCall {
  EnrolmentCall(this.offeringId, this.status, this.page, this.pageSize);

  final String offeringId;
  final EnrolmentStatus? status;
  final int? page;
  final int? pageSize;
}

class SearchCall {
  SearchCall(this.query, this.page);

  final String? query;
  final int? page;
}

/// The Students Admin repository over lists in memory. It records what the
/// pages asked for.
class FakeStudentsAdminRepository implements StudentsAdminRepository {
  FakeStudentsAdminRepository({
    this.offerings = const [],
    List<Enrolment>? enrolments,
    this.students = const [],
  }) : enrolments = enrolments ?? [];

  List<AdminOffering> offerings;
  List<Enrolment> enrolments;
  List<StudentLookupEntry> students;

  final List<String> offeringCalls = [];
  final List<EnrolmentCall> enrolmentCalls = [];
  final List<SearchCall> searches = [];
  final List<(String, String)> enrolled = [];
  final List<(String, EnrolmentStatus)> changed = [];

  Failure? offeringsFailure;
  Failure? enrolmentsFailure;
  Failure? searchFailure;
  Failure? enrolFailure;
  Failure? changeFailure;

  /// When set, `enrol` and `changeStatus` wait for it first.
  Future<void>? gate;

  @override
  Future<Result<Paged<AdminOffering>>> listOfferings({
    int? page,
    int? pageSize,
  }) async {
    offeringCalls.add('$page $pageSize');
    final f = offeringsFailure;
    return f != null ? Err(f) : Ok(slice(offerings, page, pageSize));
  }

  @override
  Future<Result<Paged<Enrolment>>> listEnrolments(
    String offeringId, {
    EnrolmentStatus? status,
    int? page,
    int? pageSize,
  }) async {
    enrolmentCalls.add(EnrolmentCall(offeringId, status, page, pageSize));
    final f = enrolmentsFailure;
    if (f != null) return Err(f);
    return Ok(
      slice(
        [
          for (final e in enrolments)
            if (e.offeringId == offeringId &&
                (status == null || e.status == status))
              e,
        ],
        page,
        pageSize,
      ),
    );
  }

  @override
  Future<Result<Paged<StudentLookupEntry>>> searchStudents({
    String? query,
    int? page,
    int? pageSize,
  }) async {
    searches.add(SearchCall(query, page));
    final f = searchFailure;
    if (f != null) return Err(f);
    final q = (query ?? '').toLowerCase();
    return Ok(
      slice(
        [
          for (final s in students)
            if (q.isEmpty ||
                s.fullName.toLowerCase().contains(q) ||
                (s.universityId ?? '').toLowerCase().contains(q))
              s,
        ],
        page,
        pageSize,
      ),
    );
  }

  @override
  Future<Result<void>> enrol(String offeringId, String studentId) async {
    enrolled.add((offeringId, studentId));
    await gate;
    final f = enrolFailure;
    if (f != null) return Err<void>(f);
    final who = students.where((s) => s.id == studentId).firstOrNull;
    enrolments = [
      ...enrolments,
      enrolment(
        'e-new',
        offeringId: offeringId,
        studentId: studentId,
        name: who?.fullName ?? 'New student',
        universityId: who?.universityId,
      ),
    ];
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> changeStatus(
    String enrolmentId,
    EnrolmentStatus status,
  ) async {
    changed.add((enrolmentId, status));
    await gate;
    final f = changeFailure;
    if (f != null) return Err<void>(f);
    enrolments = [
      for (final e in enrolments)
        if (e.id == enrolmentId)
          enrolment(
            e.id,
            offeringId: e.offeringId,
            studentId: e.studentId,
            name: e.fullName,
            universityId: e.universityId,
            status: status,
            enrolledAt: e.enrolledAt,
          )
        else
          e,
    ];
    return const Ok<void>(null);
  }
}

// --------------------------------------------------------------------- app

/// The Students Admin routes over a fake repository.
class StudentsAdminApp {
  StudentsAdminApp({FakeStudentsAdminRepository? repo, this.user})
    : repo = repo ?? FakeStudentsAdminRepository();

  final FakeStudentsAdminRepository repo;
  final AppUser? user;

  List<Override> get overrides => [
    sessionControllerProvider.overrideWith(
      () => FakeSessionController(
        SessionSignedIn(user ?? makeUser(global: const {Role.studentsAdmin})),
      ),
    ),
    studentsAdminRepositoryProvider.overrideWithValue(repo),
    announcementRepositoryProvider.overrideWithValue(
      FakeAnnouncementRepository(const []),
    ),
  ];

  late GoRouter router;

  Future<void> pump(
    WidgetTester tester,
    String location, {
    double width = 1200,
    double height = 900,
    List<Override> extra = const [],
  }) async {
    setWindow(tester, width, height);
    await tester.pumpWidget(const SizedBox.shrink());
    router = GoRouter(
      initialLocation: location,
      routes: [...studentsAdminRoutes, ...announcementsRoutes],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...overrides, ...extra],
        child: MaterialApp.router(
          theme: buildTheme(Brightness.light),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String get location => router.routeInformationProvider.value.uri.toString();

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The dialog's button (not a button of the page under it).
Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(FilledButton, label),
);

Future<void> settleMicrotasks() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
