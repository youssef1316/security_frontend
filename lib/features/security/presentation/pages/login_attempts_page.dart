import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../domain/entities/login_attempt.dart';
import '../../domain/entities/report_queries.dart';
import '../../security_strings.dart';
import '../viewmodels/login_attempt_view_models.dart';
import '../viewmodels/report_filter_state.dart';
import '../widgets/report_cells.dart';
import '../widgets/report_filter_bar.dart';
import '../widgets/report_page_shell.dart';

/// `/admin/security/login-attempts`: every login attempt of a period, newest
/// first. The result is a chip with its words ("Success" or "Failed").
class LoginAttemptsPage extends ConsumerStatefulWidget {
  const LoginAttemptsPage({super.key});

  @override
  ConsumerState<LoginAttemptsPage> createState() => _LoginAttemptsPageState();
}

class _LoginAttemptsPageState extends ConsumerState<LoginAttemptsPage>
    with ReportFormMixin<LoginAttemptsPage> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _ip = TextEditingController();
  LoginOutcome? _outcome;

  @override
  void dispose() {
    _email.dispose();
    _ip.dispose();
    super.dispose();
  }

  void _apply() => ref
      .read(loginAttemptFiltersViewModelProvider.notifier)
      .apply(span: span, email: _email.text, ip: _ip.text, outcome: _outcome);

  void _clear() {
    setState(() {
      resetRange();
      _outcome = null;
    });
    _email.clear();
    _ip.clear();
    ref.read(loginAttemptFiltersViewModelProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(loginAttemptFiltersViewModelProvider);
    final attempts = ref.watch(loginAttemptListViewModelProvider);
    final errors = {...serverFieldErrors(attempts.error), ...filters.errors};
    return ReportPageShell(
      title: SecurityStrings.loginAttemptsTitle,
      notice: filters.notice,
      filterBar: ReportFilterBar(
        generation: formGeneration,
        onRangeChanged: onRangeChanged,
        rangeError: errors[FilterField.range],
        onApply: _apply,
        onClear: _clear,
        fields: [
          TextField(
            controller: _email,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.emailAddress,
            onSubmitted: (_) => _apply(),
            decoration: InputDecoration(
              labelText: SecurityStrings.emailContainsLabel,
              errorText: errors[FilterField.email],
            ),
          ),
          TextField(
            controller: _ip,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _apply(),
            decoration: InputDecoration(
              labelText: SecurityStrings.ipLabel,
              errorText: errors[FilterField.ip],
            ),
          ),
          DropdownButtonFormField<LoginOutcome?>(
            key: ValueKey('outcome-$formGeneration'),
            initialValue: _outcome,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: SecurityStrings.outcomeLabel,
              errorText: errors[FilterField.outcome],
            ),
            items: [
              for (final outcome in <LoginOutcome?>[
                null,
                ...LoginOutcome.values,
              ])
                DropdownMenuItem<LoginOutcome?>(
                  value: outcome,
                  child: Text(loginOutcomeLabel(outcome)),
                ),
            ],
            onChanged: (value) => setState(() => _outcome = value),
          ),
        ],
      ),
      body: ReportBody<LoginAttempt>(
        value: attempts,
        onRetry: () => ref.invalidate(loginAttemptListViewModelProvider),
        data: (page) => PagedTable<LoginAttempt>(
          emptyText: SecurityStrings.noLoginAttempts,
          page: page,
          onPageChanged: (p) =>
              ref.read(loginAttemptListViewModelProvider.notifier).goToPage(p),
          columns: [
            PagedColumn(
              'Attempted at',
              (a) => Text(formatDateTime(a.attemptedAt)),
            ),
            PagedColumn('Email', (a) => textCell(a.email)),
            PagedColumn('User ID', (a) => selectableCell(a.userId)),
            PagedColumn('IP address', (a) => textCell(a.ipAddress)),
            PagedColumn(
              'Result',
              (a) => a.succeeded
                  ? const StatusChip(
                      SecurityStrings.success,
                      tone: StatusTone.success,
                    )
                  : const StatusChip(
                      SecurityStrings.failed,
                      tone: StatusTone.error,
                    ),
            ),
            PagedColumn('Failure reason', (a) => textCell(a.failureReason)),
          ],
        ),
      ),
    );
  }
}
