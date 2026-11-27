import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/paged.dart';
import '../../domain/entities/access_report.dart';
import '../../domain/entities/report_queries.dart';
import '../../domain/entities/report_span.dart';
import '../../domain/security_rules.dart';
import '../../security_providers.dart';
import '../../security_strings.dart';
import 'report_filter_state.dart';
import 'report_loading.dart';

part 'access_report_view_models.g.dart';

/// The filters of the access report. [initialUserId] comes from the route
/// (`?userId=`). The page has already checked that it is a UUID.
@riverpod
class AccessFiltersViewModel extends _$AccessFiltersViewModel {
  @override
  ReportFilterState<AccessQuery> build(String? initialUserId) =>
      ReportFilterState(query: AccessQuery(userId: initialUserId));

  void apply({ReportSpan? span, String userId = ''}) {
    final user = cleanText(userId);
    final errors = checkCommonFilters(span: span, userId: user);
    if (errors.isNotEmpty) {
      state = state.withErrors(errors);
      return;
    }
    state = state.applied(AccessQuery(span: span, userId: user));
  }

  /// Clear removes the user too, even one that came from the route.
  void clear() => state = state.applied(const AccessQuery());

  void showDepthNotice() =>
      state = state.withNotice(SecurityStrings.depthExceeded);

  void clearNotice() {
    if (state.notice != null) state = state.withNotice(null);
  }
}

/// The access report, one page of users at a time.
@riverpod
class AccessReportViewModel extends _$AccessReportViewModel {
  int _request = 0;

  @override
  Future<Paged<AccessUserReport>> build(String? initialUserId) {
    ref.watch(
      accessFiltersViewModelProvider(initialUserId).select((s) => s.revision),
    );
    return _load(1);
  }

  Future<Paged<AccessUserReport>> _load(int page) async => unwrapPage(
    await ref.read(getAccessReportProvider)(
      ref.read(accessFiltersViewModelProvider(initialUserId)).query,
      page: page,
      pageSize: accessReportPageSize,
    ),
  );

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final filters = ref.read(
      accessFiltersViewModelProvider(initialUserId).notifier,
    );
    if (exceedsReportDepth(page, accessReportPageSize)) {
      filters.showDepthNotice();
      return;
    }
    filters.clearNotice();
    final request = ++_request;
    state = const AsyncLoading<Paged<AccessUserReport>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
