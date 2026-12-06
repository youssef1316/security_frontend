import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/network/paged.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:frontend/features/director/domain/entities/course.dart';
import 'package:frontend/features/director/domain/entities/department.dart';
import 'package:frontend/features/director/domain/entities/director_assignment.dart';
import 'package:frontend/features/director/domain/entities/offering_input.dart';
import 'package:frontend/features/director/domain/entities/staff.dart';
import 'package:frontend/features/director/domain/repositories/director_repository.dart';

import '../../support/harness.dart';
import '../student_support.dart' show slice;

/// A Course Director of [offeringId]: the global role and the course-scoped
/// row the server gives (D54).
AppUser directorOf(String offeringId, {bool withDepartment = true}) => makeUser(
  global: const {Role.courseDirector},
  offering: [OfferingRole(offeringId, Role.courseDirector)],
  departmentId: withDepartment ? 'd1' : null,
  departmentName: withDepartment ? 'Computer Science' : null,
);

DirectorAssignment directorAssignment(
  String id, {
  String offeringId = 'o1',
  String title = 'Essay',
  DateTime? dueAt,
  double maxMark = 100,
}) => DirectorAssignment(
  id: id,
  offeringId: offeringId,
  title: title,
  dueAt: dueAt ?? DateTime.utc(2026, 12, 1, 12),
  maxMark: maxMark,
);

StaffMember staffMember(
  String id, {
  String name = 'Tara TA',
  String? universityId = 'T100',
  StaffRole role = StaffRole.ta,
  DateTime? validUntil,
}) => StaffMember(
  userId: id,
  fullName: name,
  universityId: universityId,
  role: role,
  validFrom: DateTime.utc(2026, 9, 1, 8),
  validUntil: validUntil,
);

StaffDirectoryEntry person(
  String id, {
  String name = 'Pat Person',
  String? universityId = 'P100',
}) => StaffDirectoryEntry(id: id, fullName: name, universityId: universityId);

const departmentsFixture = [
  Department(
    id: 'd1',
    code: 'CS',
    name: 'Computer Science',
    programmes: [
      Programme(id: 'p1', code: 'BSC', name: 'BSc Computing'),
      Programme(id: 'p2', code: 'MSC', name: 'MSc Security'),
    ],
  ),
  Department(
    id: 'd2',
    code: 'MA',
    name: 'Mathematics',
    programmes: [Programme(id: 'p3', code: 'PURE', name: 'Pure Maths')],
  ),
];

class StaffSearch {
  StaffSearch(this.role, this.query, this.page);

  final StaffRole role;
  final String? query;
  final int? page;
}

/// The Course Director repository over lists in memory. It records what the
/// pages asked for.
class FakeDirectorRepository implements DirectorRepository {
  FakeDirectorRepository({
    this.departments = departmentsFixture,
    this.assignments = const [],
    this.staff = const [],
    this.people = const [],
  });

  List<Department> departments;
  List<DirectorAssignment> assignments;
  List<StaffMember> staff;

  /// The staff directory (the same people for every role).
  List<StaffDirectoryEntry> people;

  final List<CourseInput> courses = [];
  final List<(String, OfferingInput)> offerings = [];
  final List<(String, double)> passingGrades = [];
  final List<(String, StaffAssignmentInput)> assigned = [];
  final List<(String, String, StaffRole)> ended = [];
  final List<StaffSearch> searches = [];
  final List<String> assignmentCalls = [];

  Failure? departmentsFailure;
  Failure? createCourseFailure;
  Failure? createOfferingFailure;
  Failure? passingGradeFailure;
  Failure? assignFailure;
  Failure? endFailure;
  Failure? staffFailure;
  Failure? assignmentsFailure;

  /// The id of the next created course.
  String newCourseId = 'c-new';

  @override
  Future<Result<List<Department>>> listDepartments() async {
    final f = departmentsFailure;
    return f != null ? Err(f) : Ok(departments);
  }

  @override
  Future<Result<CreatedCourse>> createCourse(CourseInput input) async {
    courses.add(input);
    final f = createCourseFailure;
    if (f != null) return Err(f);
    return Ok(CreatedCourse(id: newCourseId, code: input.code));
  }

  @override
  Future<Result<void>> createOffering(
    String courseId,
    OfferingInput input,
  ) async {
    offerings.add((courseId, input));
    final f = createOfferingFailure;
    return f != null ? Err<void>(f) : const Ok<void>(null);
  }

  @override
  Future<Result<void>> setPassingGrade(
    String offeringId,
    double passingGrade,
  ) async {
    passingGrades.add((offeringId, passingGrade));
    final f = passingGradeFailure;
    return f != null ? Err<void>(f) : const Ok<void>(null);
  }

  @override
  Future<Result<Paged<DirectorAssignment>>> listAssignments(
    String offeringId, {
    int? page,
    int? pageSize,
  }) async {
    assignmentCalls.add('$offeringId $page $pageSize');
    final f = assignmentsFailure;
    if (f != null) return Err(f);
    return Ok(
      slice(
        [
          for (final a in assignments)
            if (a.offeringId == offeringId) a,
        ],
        page,
        pageSize,
      ),
    );
  }

  @override
  Future<Result<List<StaffMember>>> listStaff(String offeringId) async {
    final f = staffFailure;
    return f != null ? Err(f) : Ok(List.of(staff));
  }

  @override
  Future<Result<void>> assignStaff(
    String offeringId,
    StaffAssignmentInput input,
  ) async {
    assigned.add((offeringId, input));
    final f = assignFailure;
    if (f != null) return Err<void>(f);
    final who = people.where((p) => p.id == input.userId).firstOrNull;
    staff = [
      ...staff,
      StaffMember(
        userId: input.userId,
        fullName: who?.fullName ?? 'New person',
        universityId: who?.universityId,
        role: input.role,
        validFrom: DateTime.utc(2026, 11, 22),
        validUntil: input.validUntil,
      ),
    ];
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> endStaffAssignment(
    String offeringId,
    String userId,
    StaffRole role,
  ) async {
    ended.add((offeringId, userId, role));
    final f = endFailure;
    if (f != null) return Err<void>(f);
    staff = [
      for (final m in staff)
        if (!(m.userId == userId && m.role == role)) m,
    ];
    return const Ok<void>(null);
  }

  @override
  Future<Result<Paged<StaffDirectoryEntry>>> searchStaffDirectory({
    required StaffRole role,
    String? query,
    int? page,
    int? pageSize,
  }) async {
    searches.add(StaffSearch(role, query, page));
    final q = (query ?? '').toLowerCase();
    return Ok(
      slice(
        [
          for (final p in people)
            if (q.isEmpty ||
                p.fullName.toLowerCase().contains(q) ||
                (p.universityId ?? '').toLowerCase().contains(q))
              p,
        ],
        page,
        pageSize,
      ),
    );
  }
}
