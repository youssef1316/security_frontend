import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../courses_providers.dart';
import '../../domain/entities/offering_summary.dart';

part 'my_courses_view_model.g.dart';

/// The page size of the course list.
const int coursesPageSize = 20;

/// The student's offerings (active and completed), one page at a time.
@riverpod
class MyCoursesViewModel extends _$MyCoursesViewModel {
  int _request = 0;

  @override
  Future<Paged<OfferingSummary>> build() => _load(1);

  Future<Paged<OfferingSummary>> _load(int page) async {
    final result = await ref.read(listStudentOfferingsProvider)(
      page: page,
      pageSize: coursesPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  /// Loads another page. The old page stays visible while it loads, and only
  /// the newest request is kept.
  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Paged<OfferingSummary>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
