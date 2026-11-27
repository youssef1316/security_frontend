import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/enrolment.dart';
import '../entities/enrolment_status.dart';
import '../repositories/students_admin_repository.dart';

class ListEnrolments {
  const ListEnrolments(this._repo);

  final StudentsAdminRepository _repo;

  Future<Result<Paged<Enrolment>>> call(
    String offeringId, {
    EnrolmentStatus? status,
    int? page,
    int? pageSize,
  }) => _repo.listEnrolments(
    offeringId,
    status: status,
    page: page,
    pageSize: pageSize,
  );
}
