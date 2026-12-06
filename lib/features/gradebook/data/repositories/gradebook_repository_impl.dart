import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/gradebook.dart';
import '../../domain/repositories/gradebook_repository.dart';
import '../datasources/gradebook_remote_data_source.dart';

class GradebookRepositoryImpl implements GradebookRepository {
  GradebookRepositoryImpl(this._remote);

  final GradebookRemoteDataSource _remote;

  @override
  Future<Result<Gradebook>> get(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => guard(
    () async => (await _remote.get(
      offeringId,
      page: page,
      pageSize: pageSize,
    )).toEntity(),
  );
}
