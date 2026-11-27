import '../../../../core/error/result.dart';
import '../entities/enrolment_status.dart';
import '../repositories/students_admin_repository.dart';

class ChangeEnrolmentStatus {
  const ChangeEnrolmentStatus(this._repo);

  final StudentsAdminRepository _repo;

  Future<Result<void>> call(String enrolmentId, EnrolmentStatus status) =>
      _repo.changeStatus(enrolmentId, status);
}
