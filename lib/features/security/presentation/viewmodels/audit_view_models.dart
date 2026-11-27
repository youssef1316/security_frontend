import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/paged.dart';
import '../../domain/entities/audit_entry.dart';
import '../../domain/entities/report_queries.dart';
import '../../domain/entities/report_span.dart';
import '../../domain/security_rules.dart';
import '../../security_providers.dart';
import '../../security_strings.dart';
import 'report_filter_state.dart';
import 'report_loading.dart';

part 'audit_view_models.g.dart';

/// The filters of the audit report. Apply checks them first: a problem
/// is kept here and no request is sent.
@riverpod
class AuditFiltersViewModel extends _$AuditFiltersViewModel {
  @override
  ReportFilterState<AuditQuery> build() =>
      const ReportFilterState(query: AuditQuery());

  void apply({
    ReportSpan? span,
    String action = '',
    String userId = '',
    String entityType = '',
    String ip = '',
  }) {
    final actionName = cleanText(action);
    final user = cleanText(userId);
    final entity = cleanText(entityType);
    final address = cleanText(ip);
    final errors = checkCommonFilters(span: span, userId: user, ip: address);
    final actionProblem = tokenProblemMessage(actionName);
    if (actionProblem != null) errors[FilterField.action] = actionProblem;
    final entityProblem = tokenProblemMessage(entity);
    if (entityProblem != null) errors[FilterField.entityType] = entityProblem;
    if (errors.isNotEmpty) {
      state = state.withErrors(errors);
      return;
    }
    state = state.applied(
      AuditQuery(
        span: span,
        action: actionName,
        userId: user,
        entityType: entity,
        ip: address,
      ),
    );
  }

  void clear() => state = state.applied(const AuditQuery());

  void showDepthNotice() =>
      state = state.withNotice(SecurityStrings.depthExceeded);

  void clearNotice() {
    if (state.notice != null) state = state.withNotice(null);
  }
}

/// The audit rows, one page at a time. New filters start again at page 1.
@riverpod
class AuditListViewModel extends _$AuditListViewModel {
  int _request = 0;

  @override
  Future<Paged<AuditEntry>> build() {
    ref.watch(auditFiltersViewModelProvider.select((s) => s.revision));
    return _load(1);
  }

  Future<Paged<AuditEntry>> _load(int page) async => unwrapPage(
    await ref.read(listAuditLogsProvider)(
      ref.read(auditFiltersViewModelProvider).query,
      page: page,
      pageSize: reportPageSize,
    ),
  );

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final filters = ref.read(auditFiltersViewModelProvider.notifier);
    if (exceedsReportDepth(page, reportPageSize)) {
      filters.showDepthNotice();
      return;
    }
    filters.clearNotice();
    final request = ++_request;
    state = const AsyncLoading<Paged<AuditEntry>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
