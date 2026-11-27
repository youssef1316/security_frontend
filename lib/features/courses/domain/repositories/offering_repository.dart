import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../entities/offering_summary.dart';

abstract interface class OfferingRepository {
  /// `GET /api/student/offerings` (active and completed enrolments).
  Future<Result<Paged<OfferingSummary>>> listStudentOfferings({
    int? page,
    int? pageSize,
  });

  /// `GET /api/staff/offerings` (TA and Lecturer).
  Future<Result<Paged<OfferingSummary>>> listStaffOfferings({
    int? page,
    int? pageSize,
  });

  /// `GET /api/director/offerings`: the offerings the Course Director directs.
  Future<Result<Paged<OfferingSummary>>> listDirectedOfferings({
    int? page,
    int? pageSize,
  });
}
