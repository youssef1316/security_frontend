import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/paged.dart';
import '../../domain/entities/incident.dart';
import '../../domain/entities/report_queries.dart';
import '../../domain/entities/report_span.dart';
import '../../domain/security_rules.dart';
import '../../security_providers.dart';
import '../../security_strings.dart';
import 'report_filter_state.dart';
import 'report_loading.dart';

part 'incident_view_models.g.dart';

/// The filters of the incidents report. Apply checks them first: a problem
/// is kept here and no request is sent.
@riverpod
class IncidentFiltersViewModel extends _$IncidentFiltersViewModel {
  @override
  ReportFilterState<IncidentQuery> build() =>
      const ReportFilterState(query: IncidentQuery());

  void apply({
    ReportSpan? span,
    IncidentType? type,
    String userId = '',
    String ip = '',
  }) {
    final user = cleanText(userId);
    final address = cleanText(ip);
    final errors = checkCommonFilters(span: span, userId: user, ip: address);
    if (errors.isNotEmpty) {
      state = state.withErrors(errors);
      return;
    }
    state = state.applied(
      IncidentQuery(span: span, type: type, userId: user, ip: address),
    );
  }

  void clear() => state = state.applied(const IncidentQuery());

  void showDepthNotice() =>
      state = state.withNotice(SecurityStrings.depthExceeded);

  void clearNotice() {
    if (state.notice != null) state = state.withNotice(null);
  }
}

/// The incidents, one page at a time. New filters start again at page 1.
@riverpod
class IncidentListViewModel extends _$IncidentListViewModel {
  int _request = 0;

  @override
  Future<Paged<Incident>> build() {
    ref.watch(incidentFiltersViewModelProvider.select((s) => s.revision));
    return _load(1);
  }

  Future<Paged<Incident>> _load(int page) async => unwrapPage(
    await ref.read(listIncidentsProvider)(
      ref.read(incidentFiltersViewModelProvider).query,
      page: page,
      pageSize: reportPageSize,
    ),
  );

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final filters = ref.read(incidentFiltersViewModelProvider.notifier);
    if (exceedsReportDepth(page, reportPageSize)) {
      filters.showDepthNotice();
      return;
    }
    filters.clearNotice();
    final request = ++_request;
    state = const AsyncLoading<Paged<Incident>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
