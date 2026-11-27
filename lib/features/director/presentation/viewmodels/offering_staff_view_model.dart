import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../director_providers.dart';
import '../../domain/entities/staff.dart';

part 'offering_staff_view_model.g.dart';

/// The TA and Lecturer rows of one directed offering (not paged).
@riverpod
class OfferingStaffViewModel extends _$OfferingStaffViewModel {
  @override
  Future<List<StaffMember>> build(String offeringId) => _load();

  Future<List<StaffMember>> _load() async {
    final result = await ref.read(listOfferingStaffProvider)(offeringId);
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }
}
