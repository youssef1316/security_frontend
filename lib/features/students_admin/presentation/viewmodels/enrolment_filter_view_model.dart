import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/entities/enrolment_status.dart';

part 'enrolment_filter_view_model.g.dart';

/// The status filter of the enrolments page (null is "All"). Changing it
/// makes the list load again from page 1.
@riverpod
class EnrolmentFilter extends _$EnrolmentFilter {
  @override
  EnrolmentStatus? build(String offeringId) => null;

  // A named method, not a setter: Riverpod notifiers expose `state`.
  // ignore: use_setters_to_change_properties
  void select(EnrolmentStatus? status) => state = status;
}
