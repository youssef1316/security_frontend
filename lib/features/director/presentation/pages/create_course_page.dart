import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../../../core/ui/widgets/inline_notice.dart';
import '../../../../core/ui/widgets/responsive_form.dart';
import '../../director_strings.dart';
import '../../domain/director_rules.dart';
import '../../domain/entities/department.dart';
import '../viewmodels/course_department_provider.dart';
import '../viewmodels/create_course_view_model.dart';
import '../viewmodels/departments_view_model.dart';

/// `/director/courses/new`: create a course. The department is the director's
/// own (from `GET /api/me`): it is shown read-only, never chosen or sent. A
/// director with no department sees a message and cannot submit. There is no
/// course list (B2), so after `201` the page goes straight to "Create
/// offering" for the new course.
class CreateCoursePage extends ConsumerWidget {
  const CreateCoursePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final department = ref.watch(courseDepartmentProvider);
    return RoleScaffold(
      title: DirectorStrings.createCourseTitle,
      body: ResponsiveForm(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: department == null
              // No department: no programmes to load, and nothing to send.
              ? const _CourseForm(department: null, departments: [])
              : Consumer(
                  builder: (context, ref, _) {
                    final departments = ref.watch(departmentsProvider);
                    return AsyncValueView<List<Department>>(
                      value: departments,
                      onRetry: () => ref.invalidate(departmentsProvider),
                      data: (list) => _CourseForm(
                        department: department,
                        departments: list,
                      ),
                    );
                  },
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
  const _CourseForm({required this.department, required this.departments});

  /// The director's own department, or null when there is none.
  final CourseDepartment? department;

  /// All departments with their programmes (to find the programmes of
  /// [department]).
  final List<Department> departments;

  @override
  ConsumerState<_CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends ConsumerState<_CourseForm> {
  final _code = TextEditingController();
  final _title = TextEditingController();
  final _credits = TextEditingController();
  final _description = TextEditingController();
  String? _programmeId;

  @override
  void dispose() {
    _code.dispose();
    _title.dispose();
    _credits.dispose();
    _description.dispose();
    super.dispose();
  }

  Department? get _department {
    final own = widget.department;
    if (own == null) return null;
    return widget.departments.where((d) => d.id == own.id).firstOrNull;
  }

  void _submit() {
    if (ref.read(createCourseViewModelProvider).submitting) return;
    ref
        .read(createCourseViewModelProvider.notifier)
        .submit(
          code: _code.text,
          title: _title.text,
          creditsText: _credits.text,
          description: _description.text,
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
    final department = widget.department;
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
            // Read-only: the department is the director's own.
            Semantics(
              container: true,
              label: DirectorStrings.departmentLabel,
              child: InputDecorator(
                key: const ValueKey('department'),
                decoration: const InputDecoration(
                  labelText: DirectorStrings.departmentLabel,
                  helperText: DirectorStrings.departmentHelp,
                ),
                child: Text(
                  department?.name ?? DirectorStrings.noDepartmentValue,
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              key: const ValueKey('programme'),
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
              onChanged: busy || department == null
                  ? null
                  : (id) => setState(() => _programmeId = id),
            ),
            if (department == null) ...[
              const SizedBox(height: 16),
              const InlineNotice(DirectorStrings.noDepartment),
            ],
            if (state.errorMessage != null) ...[
              const SizedBox(height: 16),
              ErrorText(state.errorMessage!),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: busy || department == null ? null : _submit,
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
