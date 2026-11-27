import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../domain/entities/enrolment.dart';
import '../../domain/entities/enrolment_status.dart';
import '../../domain/students_admin_rules.dart';
import '../../students_admin_providers.dart';
import 'enrolment_filter_view_model.dart';

part 'offering_enrolments_view_model.g.dart';

/// The enrolments of one offering, filtered by status, one page at a time. A
/// new filter starts again at page 1.
@riverpod
class OfferingEnrolmentsViewModel extends _$OfferingEnrolmentsViewModel {
  int _request = 0;
  int _page = 1;

  @override
  Future<Paged<Enrolment>> build(String offeringId) {
    _page = 1;
    return _load(ref.watch(enrolmentFilterProvider(offeringId)), 1);
  }

  Future<Paged<Enrolment>> _load(EnrolmentStatus? status, int page) async {
    final result = await ref.read(listEnrolmentsProvider)(
      offeringId,
      status: status,
      page: page,
      pageSize: enrolmentsPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Paged<Enrolment>>();
    final next = await AsyncValue.guard(
      () => _load(ref.read(enrolmentFilterProvider(offeringId)), page),
    );
    if (!ref.mounted || request != _request) return;
    if (next.hasValue) _page = page;
    state = next;
  }

  /// Loads the current page again (after an enrolment or a status change). When
  /// the page is now past the end, the last page is shown.
  Future<void> reload() async {
    final request = ++_request;
    final status = ref.read(enrolmentFilterProvider(offeringId));
    final next = await AsyncValue.guard(() async {
      final page = await _load(status, _page);
      if (page.items.isEmpty && _page > 1 && page.totalPages > 0) {
        return _load(status, page.totalPages);
      }
      return page;
    });
    if (!ref.mounted || request != _request) return;
    if (next.hasValue) _page = next.requireValue.page;
    state = next;
  }
}
