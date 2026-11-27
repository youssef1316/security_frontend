import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/assignment.dart';
import '../entities/assignment_input.dart';

abstract interface class AssignmentRepository {
  /// `GET /api/offerings/{offeringId}/assignments`, ordered by due date.
  Future<Result<Paged<Assignment>>> list(
    String offeringId, {
    int? page,
    int? pageSize,
  });

  /// `POST /api/offerings/{offeringId}/assignments`.
  Future<Result<Assignment>> create(String offeringId, AssignmentInput input);

  /// `PUT /api/offerings/{offeringId}/assignments/{assignmentId}`: replaces
  /// the fields.
  Future<Result<Assignment>> update(
    String offeringId,
    String assignmentId,
    AssignmentInput input,
  );
}
