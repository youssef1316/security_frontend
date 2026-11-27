import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/course_material.dart';
import '../repositories/material_repository.dart';

class ListMaterials {
  const ListMaterials(this._repo);

  final MaterialRepository _repo;

  Future<Result<Paged<CourseMaterial>>> call(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => _repo.list(offeringId, page: page, pageSize: pageSize);
}
