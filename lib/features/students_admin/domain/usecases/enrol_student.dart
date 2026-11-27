import '../../../../core/error/result.dart';
import '../repositories/students_admin_repository.dart';

class EnrolStudent {
  const EnrolStudent(this._repo);

  final StudentsAdminRepository _repo;

  Future<Result<void>> call(String offeringId, String studentId) =>
      _repo.enrol(offeringId, studentId);
}
