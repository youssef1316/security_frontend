import '../../../../core/error/result.dart';
import '../entities/gradebook.dart';

abstract interface class GradebookRepository {
  /// One page of the gradebook of [offeringId] (staff and Course Director).
  Future<Result<Gradebook>> get(String offeringId, {int? page, int? pageSize});
}
