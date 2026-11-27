import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../courses_providers.dart';
import '../../domain/entities/offering_summary.dart';

part 'teaching_offerings_view_model.g.dart';

/// The page size of the teaching list.
const int teachingPageSize = 20;

/// The offerings the TA or Lecturer teaches, one page at a time.
@riverpod
class TeachingOfferingsViewModel extends _$TeachingOfferingsViewModel {
  int _request = 0;

  @override
  Future<Paged<OfferingSummary>> build() => _load(1);

  Future<Paged<OfferingSummary>> _load(int page) async {
    final result = await ref.read(listStaffOfferingsProvider)(
      page: page,
      pageSize: teachingPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Paged<OfferingSummary>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
