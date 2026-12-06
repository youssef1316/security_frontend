import '../../../../core/error/result.dart';
import '../repositories/material_repository.dart';

/// Hides a material from students, or shows it again (staff only).
class SetMaterialVisibility {
  const SetMaterialVisibility(this._repo);

  final MaterialRepository _repo;

  Future<Result<void>> call(
    String offeringId,
    String materialId, {
    required bool hidden,
  }) => _repo.setVisibility(offeringId, materialId, hidden: hidden);
}
