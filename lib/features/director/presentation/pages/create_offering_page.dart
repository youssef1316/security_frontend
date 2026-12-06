import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/responsive_form.dart';
import '../../../../core/utils/date_format.dart';
import '../../../assignments/assignments_strings.dart';
import '../../director_strings.dart';
import '../../domain/director_rules.dart';
import '../../domain/semester.dart';
import '../viewmodels/create_offering_view_model.dart';

/// `/director/courses/:courseId/offerings/new`: create an offering of a
/// course. After `201` the page goes back to the directed offerings.
class CreateOfferingPage extends ConsumerStatefulWidget {
  const CreateOfferingPage({super.key, required this.courseId});

  final String courseId;

  @override
  ConsumerState<CreateOfferingPage> createState() => _CreateOfferingPageState();
}

class _CreateOfferingPageState extends ConsumerState<CreateOfferingPage> {
  final _year = TextEditingController();
  final _passingGrade = TextEditingController(
    text: formatMark(defaultPassingGrade),
  );
  Semester? _semester;

  CreateOfferingViewModelProvider get _provider =>
      createOfferingViewModelProvider(widget.courseId);

  @override
  void dispose() {
    _year.dispose();
    _passingGrade.dispose();
    super.dispose();
  }

  void _submit() {
    if (ref.read(_provider).submitting) return;
    ref
        .read(_provider.notifier)
        .submit(
          academicYear: _year.text,
          semester: _semester,
          passingGradeText: _passingGrade.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    ref.listen(_provider.select((s) => s.created), (previous, created) {
      if (!created) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text(DirectorStrings.offeringCreated)),
      );
      context.go(Routes.director);
    });
    final busy = state.submitting;
    return RoleScaffold(
      title: DirectorStrings.createOfferingTitle,
      body: ResponsiveForm(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: SingleChildScrollView(
            child: Form(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _year,
                    enabled: !busy,
                    maxLength: 7,
                    keyboardType: TextInputType.datetime,
                    forceErrorText: state.academicYearError,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: DirectorStrings.academicYearLabel,
                      helperText: DirectorStrings.academicYearHelp,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<Semester>(
                    key: const ValueKey('term'),
                    initialValue: _semester,
                    isExpanded: true,
                    forceErrorText: state.termError,
                    decoration: const InputDecoration(
                      labelText: DirectorStrings.termLabel,
                    ),
                    items: [
                      for (final semester in Semester.values)
                        DropdownMenuItem(
                          value: semester,
                          child: Text(semester.apiName),
                        ),
                    ],
                    onChanged: busy
                        ? null
                        : (value) => setState(() => _semester = value),
                  ),
                  const SizedBox(height: 16),
                  _CalculatedDates(dates: _semester?.datesFor(_year.text)),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passingGrade,
                    enabled: !busy,
                    maxLength: 6,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    forceErrorText: state.passingGradeError,
                    decoration: const InputDecoration(
                      labelText: DirectorStrings.passingGradeLabel,
                      helperText: DirectorStrings.passingGradeHelp,
                    ),
                  ),
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    ErrorText(state.errorMessage!),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: busy ? null : _submit,
                    child: Text(
                      busy ? DirectorStrings.creating : DirectorStrings.create,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The start and end date the server will calculate, shown read-only. They
/// follow the year and the semester the user typed. They are never sent.
class _CalculatedDates extends StatelessWidget {
  const _CalculatedDates({required this.dates});

  final SemesterDates? dates;

  @override
  Widget build(BuildContext context) {
    final value = dates;
    final text = value == null
        ? DirectorStrings.datesPending
        : '${DateOnly.display(value.start)} to ${DateOnly.display(value.end)}';
    return Semantics(
      container: true,
      label: DirectorStrings.datesLabel,
      child: InputDecorator(
        key: const ValueKey('calculated-dates'),
        decoration: const InputDecoration(
          labelText: DirectorStrings.datesLabel,
          helperText: DirectorStrings.datesHelp,
        ),
        child: Text(text),
      ),
    );
  }
}
