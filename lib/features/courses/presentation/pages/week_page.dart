import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/week_groups.dart';
import '../../../assignments/assignments_strings.dart';
import '../../../assignments/presentation/widgets/assignment_form_dialog.dart';
import '../../../assignments/presentation/widgets/week_assignments_list.dart';
import '../../courses_strings.dart';
import '../widgets/material_upload_dialog.dart';
import '../widgets/offering_shell.dart';
import '../widgets/week_materials_list.dart';

/// `/offerings/:offeringId/weeks/:week`: what one week holds. [weekParam] is
/// the path value: `1` to the week count, or `general`. Shows the materials,
/// then the assignments (submission points) of that week. Staff (TA,
/// Lecturer) also get "Upload material" and "New assignment", with this week
/// already selected.
class WeekPage extends StatelessWidget {
  const WeekPage({
    super.key,
    required this.offeringId,
    required this.weekParam,
  });

  final String offeringId;
  final String weekParam;

  @override
  Widget build(BuildContext context) {
    int? week;
    var valid = true;
    try {
      week = Routes.parseWeek(weekParam);
    } on FormatException {
      valid = false;
    }
    return OfferingShell(
      offeringId: offeringId,
      tab: OfferingTab.weeks,
      actionsBuilder: (offering) => [
        if (offering.isStaff && valid && _inRange(week, offering)) ...[
          Builder(
            builder: (context) => FilledButton.icon(
              onPressed: () => unawaited(
                showMaterialUploadDialog(
                  context,
                  offeringId: offering.offeringId,
                  initialWeek: week,
                ),
              ),
              icon: const Icon(Icons.upload_file),
              label: const Text(CoursesStrings.uploadMaterial),
            ),
          ),
          Builder(
            builder: (context) => OutlinedButton.icon(
              onPressed: () => unawaited(
                showAssignmentFormDialog(
                  context,
                  offeringId: offering.offeringId,
                  initialWeek: week,
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text(AssignmentsStrings.newAssignment),
            ),
          ),
        ],
      ],
      builder: (context, offering) => _WeekBody(
        offering: offering,
        week: week,
        valid: valid && _inRange(week, offering),
      ),
    );
  }

  static bool _inRange(int? week, OfferingContext offering) =>
      week == null || week <= offering.summary.weekCount;
}

class _WeekBody extends StatelessWidget {
  const _WeekBody({
    required this.offering,
    required this.week,
    required this.valid,
  });

  final OfferingContext offering;
  final int? week;
  final bool valid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final back = Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => context.go(Routes.offeringWeeks(offering.offeringId)),
        icon: const Icon(Icons.arrow_back),
        label: const Text(CoursesStrings.backToWeeks),
      ),
    );
    if (!valid) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [back, const Text(CoursesStrings.weekNotFound)],
      );
    }

    final dates = _dates();
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(text, style: theme.textTheme.titleMedium),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        back,
        Semantics(
          header: true,
          child: Text(
            week == null ? CoursesStrings.generalWeekTitle : weekLabel(week),
            style: theme.textTheme.titleLarge,
          ),
        ),
        Text(
          week == null ? CoursesStrings.generalWeekHint : (dates ?? ''),
          style: theme.textTheme.bodyMedium,
        ),
        heading(CoursesStrings.materialsHeading),
        WeekMaterialsList(offering: offering, week: week),
        const SizedBox(height: 8),
        Text(CoursesStrings.downloadHint, style: theme.textTheme.bodySmall),
        heading(CoursesStrings.assignmentsHeading),
        WeekAssignmentsList(offering: offering, week: week),
      ],
    );
  }

  String? _dates() {
    for (final w in offering.summary.weeks) {
      if (w.number == week) {
        return '${DateOnly.display(w.startDate)} – '
            '${DateOnly.display(w.endDate)}';
      }
    }
    return null;
  }
}
