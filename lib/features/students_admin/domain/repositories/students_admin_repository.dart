import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/admin_offering.dart';
import '../entities/enrolment.dart';
import '../entities/enrolment_status.dart';
import '../entities/student_lookup_entry.dart';

abstract interface class StudentsAdminRepository {
  /// `GET /api/students-admin/offerings`.
  Future<Result<Paged<AdminOffering>>> listOfferings({
    int? page,
    int? pageSize,
  });

  /// `GET /api/students-admin/offerings/{offeringId}/enrolments?status=`.
  Future<Result<Paged<Enrolment>>> listEnrolments(
    String offeringId, {
    EnrolmentStatus? status,
    int? page,
    int? pageSize,
  });

  /// `GET /api/students-admin/students?q=`.
  Future<Result<Paged<StudentLookupEntry>>> searchStudents({
    String? query,
    int? page,
    int? pageSize,
  });

  /// `POST /api/students-admin/offerings/{offeringId}/enrolments`: `201`.
  Future<Result<void>> enrol(String offeringId, String studentId);

  /// `PATCH /api/students-admin/enrolments/{enrolmentId}`: `200`.
  Future<Result<void>> changeStatus(String enrolmentId, EnrolmentStatus status);
}
