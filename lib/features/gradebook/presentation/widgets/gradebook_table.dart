import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/ui/app_theme.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../assignments/assignments_strings.dart';
import '../../domain/entities/gradebook.dart';
import '../../gradebook_strings.dart';

/// The gradebook grid: a sticky student-name column on the left and, to its
/// right, one column per assignment, then Overall and Result. Only the right
/// part scrolls sideways (inside the table, never the page), so a student's
/// name is always next to their marks. Rows have one fixed height (and the columns
/// one fixed width, both scaled with the text size) so the two parts line up.
///
/// It only displays what the server sent: the overall grade, the Pass/Fail
/// result and the "Provisional" flag are never worked out here.
class GradebookTable extends StatefulWidget {
  const GradebookTable({
    super.key,
    required this.assignments,
    required this.students,
  });

  final List<GradebookAssignment> assignments;
  final List<GradebookStudent> students;

  @override
  State<GradebookTable> createState() => _GradebookTableState();
}

class _GradebookTableState extends State<GradebookTable> {
  final ScrollController _horizontal = ScrollController();

  static const double _assignmentWidth = 148;
  static const double _overallWidth = 136;
  static const double _resultWidth = 96;
  static const double _headerHeight = 112;
  static const double _rowHeight = 76;

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(panelRadius);
    final scale = math.max(
      1.0,
      MediaQuery.textScalerOf(context).scale(14) / 14,
    );
    final headerHeight = _headerHeight * scale;
    final rowHeight = _rowHeight * scale;
    return Semantics(
      container: true,
      label: GradebookStrings.tableLabel,
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: radius,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // A narrow name column on a phone leaves room for the marks.
              final nameWidth = math.min(
                (constraints.maxWidth < 600 ? 132.0 : 200.0) * scale,
                constraints.maxWidth * 0.5,
              );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _NamePane(
                    width: nameWidth,
                    headerHeight: headerHeight,
                    rowHeight: rowHeight,
                    students: widget.students,
                  ),
                  Expanded(
                    child: Scrollbar(
                      controller: _horizontal,
                      child: SingleChildScrollView(
                        controller: _horizontal,
                        scrollDirection: Axis.horizontal,
                        child: _DataPane(
                          assignments: widget.assignments,
                          students: widget.students,
                          headerHeight: headerHeight,
                          rowHeight: rowHeight,
                          assignmentWidth: _assignmentWidth * scale,
                          overallWidth: _overallWidth * scale,
                          resultWidth: _resultWidth * scale,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A fixed-size cell with a hairline under it.
class _Box extends StatelessWidget {
  const _Box({
    required this.width,
    required this.height,
    required this.child,
    this.header = false,
  });

  final double? width;
  final double height;
  final Widget child;
  final bool header;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: height,
      alignment: AlignmentDirectional.centerStart,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: header ? scheme.surfaceContainerLow : null,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: child,
    );
  }
}

class _NamePane extends StatelessWidget {
  const _NamePane({
    required this.width,
    required this.headerHeight,
    required this.rowHeight,
    required this.students,
  });

  final double width;
  final double headerHeight;
  final double rowHeight;
  final List<GradebookStudent> students;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Box(
            width: width,
            height: headerHeight,
            header: true,
            child: Text(
              GradebookStrings.studentColumn,
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          for (final student in students)
            _Box(
              width: width,
              height: rowHeight,
              child: Tooltip(
                message: student.displayName,
                child: Text(
                  student.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DataPane extends StatelessWidget {
  const _DataPane({
    required this.assignments,
    required this.students,
    required this.headerHeight,
    required this.rowHeight,
    required this.assignmentWidth,
    required this.overallWidth,
    required this.resultWidth,
  });

  final List<GradebookAssignment> assignments;
  final List<GradebookStudent> students;
  final double headerHeight;
  final double rowHeight;
  final double assignmentWidth;
  final double overallWidth;
  final double resultWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final a in assignments)
              _Box(
                width: assignmentWidth,
                height: headerHeight,
                header: true,
                child: _AssignmentHeader(assignment: a),
              ),
            _Box(
              width: overallWidth,
              height: headerHeight,
              header: true,
              child: Text(
                GradebookStrings.overallColumn,
                style: theme.textTheme.labelLarge?.copyWith(color: muted),
              ),
            ),
            _Box(
              width: resultWidth,
              height: headerHeight,
              header: true,
              child: Text(
                GradebookStrings.resultColumn,
                style: theme.textTheme.labelLarge?.copyWith(color: muted),
              ),
            ),
          ],
        ),
        for (final student in students)
          Row(
            children: [
              for (final a in assignments)
                _Box(
                  width: assignmentWidth,
                  height: rowHeight,
                  child: _MarkCell(
                    student: student.displayName,
                    assignment: a,
                    cell: student.cellFor(a.id),
                  ),
                ),
              _Box(
                width: overallWidth,
                height: rowHeight,
                child: _OverallCell(student: student),
              ),
              _Box(
                width: resultWidth,
                height: rowHeight,
                child: _ResultCell(result: student.result),
              ),
            ],
          ),
      ],
    );
  }
}

/// Title, weight ("30% weight" or "Ungraded") and the maximum mark.
class _AssignmentHeader extends StatelessWidget {
  const _AssignmentHeader({required this.assignment});

  final GradebookAssignment assignment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final weight = assignment.isGraded && assignment.weightPercent != null
        ? GradebookStrings.weight(formatMark(assignment.weightPercent!))
        : GradebookStrings.ungraded;
    final small = theme.textTheme.bodySmall?.copyWith(color: muted);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tooltip(
          message: assignment.title,
          child: Semantics(
            header: true,
            child: Text(
              assignment.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(color: muted),
            ),
          ),
        ),
        Text(
          weight,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: small,
        ),
        Text(
          GradebookStrings.maxMark(formatMark(assignment.maxMark)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: small,
        ),
      ],
    );
  }
}

/// One mark cell. The visible words are hidden from screen readers and
/// replaced by one sentence that also names the student and the assignment.
class _MarkCell extends StatelessWidget {
  const _MarkCell({
    required this.student,
    required this.assignment,
    required this.cell,
  });

  final String student;
  final GradebookAssignment assignment;
  final GradebookCell? cell;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final state = cell?.state ?? GradebookCellState.unknown;
    final mark = cell?.mark;
    final markText = mark == null
        ? null
        : GradebookStrings.mark(
            formatMark(mark),
            formatMark(assignment.maxMark),
          );

    final (Widget content, String spoken) = switch (state) {
      GradebookCellState.published => (
        Text(markText ?? GradebookStrings.unavailable),
        markText ?? GradebookStrings.unavailable,
      ),
      GradebookCellState.draft => (
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (markText != null) Text(markText),
            const StatusChip(GradebookStrings.draft, tone: StatusTone.warning),
          ],
        ),
        '${markText ?? ''} ${GradebookStrings.draft}'.trim(),
      ),
      GradebookCellState.awaitingGrade => (
        Text(GradebookStrings.awaitingGrade, style: muted),
        GradebookStrings.awaitingGrade,
      ),
      GradebookCellState.missing => (
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              GradebookStrings.missing,
              style: TextStyle(color: scheme.error),
            ),
            Text(
              GradebookStrings.missingCountsAsZero,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        '${GradebookStrings.missing}, ${GradebookStrings.missingCountsAsZero}',
      ),
      GradebookCellState.notDue => (
        Text(GradebookStrings.notDue, style: muted),
        GradebookStrings.notDue,
      ),
      GradebookCellState.unknown => (
        Text(GradebookStrings.unavailable, style: muted),
        'Not available',
      ),
    };
    return Semantics(
      container: true,
      label: '$student, ${assignment.title}: $spoken',
      child: ExcludeSemantics(child: content),
    );
  }
}

/// The overall percent the server sent, "Provisional" while drafts are in it,
/// or "No grades yet".
class _OverallCell extends StatelessWidget {
  const _OverallCell({required this.student});

  final GradebookStudent student;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final overall = student.overallPercent;
    if (overall == null) {
      return Text(
        GradebookStrings.noGradesYet,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          GradebookStrings.percent(formatMark(overall)),
          style: theme.textTheme.titleSmall,
        ),
        if (student.isProvisional)
          const StatusChip(
            GradebookStrings.provisional,
            tone: StatusTone.warning,
          ),
      ],
    );
  }
}

/// Pass or Fail as the server decided. Nothing is drawn for no result.
class _ResultCell extends StatelessWidget {
  const _ResultCell({required this.result});

  final GradebookResult? result;

  @override
  Widget build(BuildContext context) => switch (result) {
    GradebookResult.pass => const StatusChip(
      GradebookStrings.pass,
      tone: StatusTone.success,
    ),
    GradebookResult.fail => const StatusChip(
      GradebookStrings.fail,
      tone: StatusTone.error,
    ),
    null => Text(
      GradebookStrings.unavailable,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  };
}
