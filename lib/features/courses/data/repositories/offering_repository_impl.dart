import '../../../../core/error/result.dart';
import '../../../../core/network/guard.dart';
import '../../../../core/network/paged.dart';
import '../../domain/entities/offering_summary.dart';
import '../../domain/repositories/offering_repository.dart';
import '../datasources/course_remote_data_source.dart';
import '../paged_mapping.dart';

class OfferingRepositoryImpl implements OfferingRepository {
  OfferingRepositoryImpl(this._remote);

  final CourseRemoteDataSource _remote;

  @override
  Future<Result<Paged<OfferingSummary>>> listStudentOfferings({
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.studentOfferings(page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<Paged<OfferingSummary>>> listStaffOfferings({
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.staffOfferings(page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );

  @override
  Future<Result<Paged<OfferingSummary>>> listDirectedOfferings({
    int? page,
    int? pageSize,
  }) => guard(
    () async => mapPaged(
      await _remote.directedOfferings(page: page, pageSize: pageSize),
      (dto) => dto.toEntity(),
    ),
  );
}
