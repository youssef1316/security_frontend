import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/responsive_form.dart';
import '../../director_strings.dart';
import '../../domain/director_rules.dart';
import '../../domain/entities/department.dart';
import '../viewmodels/create_course_view_model.dart';
import '../viewmodels/departments_view_model.dart';

/// `/director/courses/new`: create a course. There is no course list (B2), so
/// after `201` the page goes straight to "Create offering" for the new course.
class CreateCoursePage extends ConsumerWidget {
  const CreateCoursePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final departments = ref.watch(departmentsProvider);
    return RoleScaffold(
      title: DirectorStrings.createCourseTitle,
      body: ResponsiveForm(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: AsyncValueView<List<Department>>(
            value: departments,
            onRetry: () => ref.invalidate(departmentsProvider),
            data: (list) => _CourseForm(departments: list),
          ),
        ),
      ),
    );
  }
}

/// Upper-cases the course code as the user types.
final TextInputFormatter _upperCase = TextInputFormatter.withFunction(
  (oldValue, newValue) => newValue.copyWith(text: newValue.text.toUpperCase()),
);

class _CourseForm extends ConsumerStatefulWidget {
  const _CourseForm({required this.departments});

  final List<Department> departments;

  @override
  ConsumerState<_CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends ConsumerState<_CourseForm> {
  final _code = TextEditingController();
  final _title = TextEditingController();
  final _credits = TextEditingController();
  final _description = TextEditingController();
  String? _departmentId;
  String? _programmeId;

  @override
  void dispose() {
    _code.dispose();
    _title.dispose();
    _credits.dispose();
    _description.dispose();
    super.dispose();
  }

  Department? get _department =>
      widget.departments.where((d) => d.id == _departmentId).firstOrNull;

  void _submit() {
    if (ref.read(createCourseViewModelProvider).submitting) return;
    ref
        .read(createCourseViewModelProvider.notifier)
        .submit(
          code: _code.text,
          title: _title.text,
          creditsText: _credits.text,
          description: _description.text,
          departmentId: _departmentId,
          programmeId: _programmeId,
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createCourseViewModelProvider);
    ref.listen(createCourseViewModelProvider.select((s) => s.createdCourseId), (
      previous,
      id,
    ) {
      if (id == null) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text(DirectorStrings.courseCreated)),
      );
      context.go(Routes.newOffering(id));
    });
    final busy = state.submitting;
    final programmes = _department?.programmes ?? const <Programme>[];
    return SingleChildScrollView(
      child: Form(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _code,
              enabled: !busy,
              maxLength: courseCodeMaxLength,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                _upperCase,
              ],
              forceErrorText: state.codeError,
              decoration: const InputDecoration(
                labelText: DirectorStrings.codeLabel,
                helperText: DirectorStrings.codeHelp,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _title,
              enabled: !busy,
              maxLength: courseTitleMaxLength,
              forceErrorText: state.titleError,
              decoration: const InputDecoration(
                labelText: DirectorStrings.titleLabel,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _credits,
              enabled: !busy,
              maxLength: 3,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              forceErrorText: state.creditsError,
              decoration: const InputDecoration(
                labelText: DirectorStrings.creditsLabel,
                helperText: DirectorStrings.creditsHelp,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _description,
              enabled: !busy,
              minLines: 3,
              maxLines: 8,
              maxLength: courseDescriptionMaxLength,
              keyboardType: TextInputType.multiline,
              forceErrorText: state.descriptionError,
              decoration: const InputDecoration(
                labelText: DirectorStrings.descriptionLabel,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              key: const ValueKey('department'),
              initialValue: _departmentId,
              isExpanded: true,
              forceErrorText: state.departmentError,
              decoration: const InputDecoration(
                labelText: DirectorStrings.departmentLabel,
              ),
              items: [
                for (final d in widget.departments)
                  DropdownMenuItem(
                    value: d.id,
                    child: Text(
                      '${d.code} · ${d.name}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: busy
                  ? null
                  : (id) => setState(() {
                      _departmentId = id;
                      // A programme belongs to one department.
                      _programmeId = null;
                    }),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              // A new key per department: the programme choice starts again.
              key: ValueKey('programme-$_departmentId'),
              initialValue: _programmeId,
              isExpanded: true,
              forceErrorText: state.programmeError,
              decoration: const InputDecoration(
                labelText: DirectorStrings.programmeLabel,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  child: Text(DirectorStrings.noProgramme),
                ),
                for (final p in programmes)
                  DropdownMenuItem<String?>(
                    value: p.id,
                    child: Text(
                      '${p.code} · ${p.name}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: busy || _departmentId == null
                  ? null
                  : (id) => setState(() => _programmeId = id),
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
    );
  }
}
