import '../../../../core/error/result.dart';
import '../repositories/material_repository.dart';

class DeleteMaterial {
  const DeleteMaterial(this._repo);

  final MaterialRepository _repo;

  Future<Result<void>> call(String offeringId, String materialId) =>
      _repo.delete(offeringId, materialId);
}
