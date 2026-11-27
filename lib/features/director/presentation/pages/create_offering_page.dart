import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/responsive_form.dart';
import '../../director_strings.dart';
import '../../domain/director_rules.dart';
import '../viewmodels/create_offering_view_model.dart';
import '../widgets/date_only_field.dart';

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
  String? _term;
  DateTime? _start;
  DateTime? _end;

  CreateOfferingViewModelProvider get _provider =>
      createOfferingViewModelProvider(widget.courseId);

  @override
  void dispose() {
    _year.dispose();
    super.dispose();
  }

  void _submit() {
    if (ref.read(_provider).submitting) return;
    ref
        .read(_provider.notifier)
        .submit(
          academicYear: _year.text,
          term: _term,
          startDate: _start,
          endDate: _end,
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
                    decoration: const InputDecoration(
                      labelText: DirectorStrings.academicYearLabel,
                      helperText: DirectorStrings.academicYearHelp,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: const ValueKey('term'),
                    initialValue: _term,
                    isExpanded: true,
                    forceErrorText: state.termError,
                    decoration: const InputDecoration(
                      labelText: DirectorStrings.termLabel,
                    ),
                    items: [
                      for (final term in offeringTerms)
                        DropdownMenuItem(value: term, child: Text(term)),
                    ],
                    onChanged: busy ? null : (term) => _term = term,
                  ),
                  const SizedBox(height: 16),
                  DateOnlyField(
                    label: DirectorStrings.startDateLabel,
                    enabled: !busy,
                    forceErrorText: state.startDateError,
                    onChanged: (d) => _start = d,
                  ),
                  const SizedBox(height: 16),
                  DateOnlyField(
                    label: DirectorStrings.endDateLabel,
                    enabled: !busy,
                    forceErrorText: state.endDateError,
                    onChanged: (d) => _end = d,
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
