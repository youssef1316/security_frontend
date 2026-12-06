import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/department.dart';
import '../../domain/entities/director_assignment.dart';
import '../../domain/entities/offering_input.dart';
import '../../domain/entities/staff.dart';
import '../../domain/repositories/director_repository.dart';
import '../datasources/director_remote_data_source.dart';

class DirectorRepositoryImpl implements DirectorRepository {
  DirectorRepositoryImpl(this._remote);

  final DirectorRemoteDataSource _remote;

  @override
  Future<Result<List<Department>>> listDepartments() => guard(
    () async => List<Department>.unmodifiable(
      (await _remote.departments()).map((d) => d.toEntity()),
    ),
  );

  @override
  Future<Result<CreatedCourse>> createCourse(CourseInput input) =>
      guard(() async => (await _remote.createCourse(input)).toEntity());

  @override
  Future<Result<void>> createOffering(String courseId, OfferingInput input) =>
      guard(() => _remote.createOffering(courseId, input));

  @override
  Future<Result<void>> setPassingGrade(
    String offeringId,
    double passingGrade,
  ) => guard(() => _remote.setPassingGrade(offeringId, passingGrade));

  @override
  Future<Result<Paged<DirectorAssignment>>> listAssignments(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.assignments(offeringId, page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<List<StaffMember>>> listStaff(String offeringId) => guard(
    () async => List<StaffMember>.unmodifiable(
      (await _remote.staff(offeringId)).map((s) => s.toEntity()),
    ),
  );

  @override
  Future<Result<void>> assignStaff(
    String offeringId,
    StaffAssignmentInput input,
  ) => guard(() => _remote.assignStaff(offeringId, input));

  @override
  Future<Result<void>> endStaffAssignment(
    String offeringId,
    String userId,
    StaffRole role,
  ) => guard(() => _remote.endStaffAssignment(offeringId, userId, role));

  @override
  Future<Result<Paged<StaffDirectoryEntry>>> searchStaffDirectory({
    required StaffRole role,
    String? query,
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.staffDirectory(
        role: role,
        query: query,
        page: page,
        pageSize: pageSize,
      ),
      (dto) => dto.toEntity(),
    ),
  );
}
