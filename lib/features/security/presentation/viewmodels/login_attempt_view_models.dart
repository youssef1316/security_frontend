import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/paged.dart';
import '../../domain/entities/login_attempt.dart';
import '../../domain/entities/report_queries.dart';
import '../../domain/entities/report_span.dart';
import '../../domain/security_rules.dart';
import '../../security_providers.dart';
import '../../security_strings.dart';
import 'report_filter_state.dart';
import 'report_loading.dart';

part 'login_attempt_view_models.g.dart';

/// The filters of the loginAttempt report. Apply checks them first: a problem
/// is kept here and no request is sent.
@riverpod
class LoginAttemptFiltersViewModel extends _$LoginAttemptFiltersViewModel {
  @override
  ReportFilterState<LoginAttemptQuery> build() =>
      const ReportFilterState(query: LoginAttemptQuery());

  void apply({
    ReportSpan? span,
    String email = '',
    String ip = '',
    LoginOutcome? outcome,
  }) {
    final mail = cleanText(email);
    final address = cleanText(ip);
    final errors = checkCommonFilters(span: span, ip: address);
    final mailProblem = emailProblemMessage(mail);
    if (mailProblem != null) errors[FilterField.email] = mailProblem;
    if (errors.isNotEmpty) {
      state = state.withErrors(errors);
      return;
    }
    state = state.applied(
      LoginAttemptQuery(span: span, email: mail, ip: address, outcome: outcome),
    );
  }

  void clear() => state = state.applied(const LoginAttemptQuery());

  void showDepthNotice() =>
      state = state.withNotice(SecurityStrings.depthExceeded);

  void clearNotice() {
    if (state.notice != null) state = state.withNotice(null);
  }
}

/// The loginAttempt rows, one page at a time. New filters start again at page 1.
@riverpod
class LoginAttemptListViewModel extends _$LoginAttemptListViewModel {
  int _request = 0;

  @override
  Future<Paged<LoginAttempt>> build() {
    ref.watch(loginAttemptFiltersViewModelProvider.select((s) => s.revision));
    return _load(1);
  }

  Future<Paged<LoginAttempt>> _load(int page) async => unwrapPage(
    await ref.read(listLoginAttemptsProvider)(
      ref.read(loginAttemptFiltersViewModelProvider).query,
      page: page,
      pageSize: reportPageSize,
    ),
  );

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final filters = ref.read(loginAttemptFiltersViewModelProvider.notifier);
    if (exceedsReportDepth(page, reportPageSize)) {
      filters.showDepthNotice();
      return;
    }
    filters.clearNotice();
    final request = ++_request;
    state = const AsyncLoading<Paged<LoginAttempt>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
