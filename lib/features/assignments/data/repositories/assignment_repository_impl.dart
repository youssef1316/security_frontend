import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/entities/assignment_input.dart';
import '../../domain/repositories/assignment_repository.dart';
import '../datasources/assignment_remote_data_source.dart';

class AssignmentRepositoryImpl implements AssignmentRepository {
  AssignmentRepositoryImpl(this._remote);

  final AssignmentRemoteDataSource _remote;

  @override
  Future<Result<Paged<Assignment>>> list(
    String offeringId, {
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.list(offeringId, page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<Assignment>> create(String offeringId, AssignmentInput input) =>
      guard(() async => (await _remote.create(offeringId, input)).toEntity());

  @override
  Future<Result<Assignment>> update(
    String offeringId,
    String assignmentId,
    AssignmentInput input,
  ) => guard(
    () async =>
        (await _remote.update(offeringId, assignmentId, input)).toEntity(),
  );
}
