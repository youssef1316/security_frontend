import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/course.dart';
import '../entities/department.dart';
import '../entities/director_assignment.dart';
import '../entities/offering_input.dart';
import '../entities/staff.dart';

abstract interface class DirectorRepository {
  /// `GET /api/departments` (unpaged).
  Future<Result<List<Department>>> listDepartments();

  /// `POST /api/courses`: `201` with the new course.
  Future<Result<CreatedCourse>> createCourse(CourseInput input);

  /// `POST /api/courses/{courseId}/offerings`: `201`.
  Future<Result<void>> createOffering(String courseId, OfferingInput input);

  /// `PATCH /api/director/offerings/{offeringId}/passing-grade` with
  /// `{passingGrade}` (0 to 100).
  Future<Result<void>> setPassingGrade(String offeringId, double passingGrade);

  /// `GET /api/director/offerings/{offeringId}/assignments` (D98).
  Future<Result<Paged<DirectorAssignment>>> listAssignments(
    String offeringId, {
    int? page,
    int? pageSize,
  });

  /// `GET /api/offerings/{offeringId}/staff` (a list, not paged).
  Future<Result<List<StaffMember>>> listStaff(String offeringId);

  /// `POST /api/offerings/{offeringId}/staff`: `201`.
  Future<Result<void>> assignStaff(
    String offeringId,
    StaffAssignmentInput input,
  );

  /// `DELETE /api/offerings/{offeringId}/staff/{userId}/{role}`: `204`.
  Future<Result<void>> endStaffAssignment(
    String offeringId,
    String userId,
    StaffRole role,
  );

  /// `GET /api/staff-directory?role=&q=`.
  Future<Result<Paged<StaffDirectoryEntry>>> searchStaffDirectory({
    required StaffRole role,
    String? query,
    int? page,
    int? pageSize,
  });
}
