import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/admin_offering.dart';
import '../../students_admin_providers.dart';

part 'admin_offering_provider.g.dart';

/// The header data of the enrolments page. There is no "get one offering"
/// route, so the offering is found again in the Students Admin list (a bounded
/// search: 10 pages of 100). A missing offering ends as a `NotFoundFailure`.
@riverpod
Future<AdminOffering> adminOfferingHeader(Ref ref, String offeringId) async {
  final result = await ref.watch(findAdminOfferingProvider)(offeringId);
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}
