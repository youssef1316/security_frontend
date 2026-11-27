import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/courses_providers.dart';
import '../../../courses/domain/entities/offering_summary.dart';

part 'directed_offerings_view_model.g.dart';

/// The page size of the directed offerings list.
const int directedPageSize = 20;

/// The offerings the Course Director directs, one page at a time.
@riverpod
class DirectedOfferingsViewModel extends _$DirectedOfferingsViewModel {
  int _request = 0;

  @override
  Future<Paged<OfferingSummary>> build() => _load(1);

  Future<Paged<OfferingSummary>> _load(int page) async {
    final result = await ref.read(listDirectedOfferingsProvider)(
      page: page,
      pageSize: directedPageSize,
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
