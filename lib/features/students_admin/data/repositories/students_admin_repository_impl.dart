import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/admin_offering.dart';
import '../../domain/entities/enrolment.dart';
import '../../domain/entities/enrolment_status.dart';
import '../../domain/entities/student_lookup_entry.dart';
import '../../domain/repositories/students_admin_repository.dart';
import '../datasources/students_admin_remote_data_source.dart';

class StudentsAdminRepositoryImpl implements StudentsAdminRepository {
  StudentsAdminRepositoryImpl(this._remote);

  final StudentsAdminRemoteDataSource _remote;

  @override
  Future<Result<Paged<AdminOffering>>> listOfferings({
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.offerings(page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<Paged<Enrolment>>> listEnrolments(
    String offeringId, {
    EnrolmentStatus? status,
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.enrolments(
        offeringId,
        status: status,
        page: page,
        pageSize: pageSize,
      ),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<Paged<StudentLookupEntry>>> searchStudents({
    String? query,
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.students(query: query, page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<void>> enrol(String offeringId, String studentId) =>
      guard(() => _remote.enrol(offeringId, studentId));

  @override
  Future<Result<void>> changeStatus(
    String enrolmentId,
    EnrolmentStatus status,
  ) => guard(() => _remote.changeStatus(enrolmentId, status));
}
