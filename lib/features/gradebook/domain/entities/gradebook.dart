import '../../../../core/network/paged.dart';

/// What a cell of the gradebook holds. [unknown] is any state this app does
/// not know: it is shown as "not available", never guessed.
enum GradebookCellState {
  published,
  draft,
  awaitingGrade,
  missing,
  notDue,
  unknown,
}

/// The server's verdict against the passing grade.
enum GradebookResult { pass, fail }

/// One column: an assignment of the offering. [weightPercent] is null when the
/// assignment is not graded (it never counts towards the overall grade).
final class GradebookAssignment {
  const GradebookAssignment({
    required this.id,
    required this.title,
    required this.maxMark,
    required this.isGraded,
    required this.dueAt,
    this.weightPercent,
  });

  final String id;
  final String title;
  final double maxMark;
  final bool isGraded;
  final double? weightPercent;
  final DateTime? dueAt;
}

/// One cell: the mark of one student on one assignment. [mark] is set only for
/// [GradebookCellState.published] and [GradebookCellState.draft].
final class GradebookCell {
  const GradebookCell({
    required this.assignmentId,
    required this.state,
    this.mark,
  });

  final String assignmentId;
  final GradebookCellState state;
  final double? mark;
}

/// One row: a student, the cells and the overall grade. The overall grade, the
/// result and [isProvisional] are worked out by the server and only displayed.
final class GradebookStudent {
  GradebookStudent({
    required this.studentId,
    required this.displayName,
    required List<GradebookCell> cells,
    required this.isProvisional,
    this.overallPercent,
    this.result,
  }) : cells = List.unmodifiable(cells),
       _byAssignment = {for (final c in cells) c.assignmentId: c};

  final String studentId;
  final String displayName;
  final List<GradebookCell> cells;

  /// Null when nothing counts yet.
  final double? overallPercent;

  /// True when a draft mark is part of [overallPercent].
  final bool isProvisional;

  /// Null when [overallPercent] is null (or the server sent an unknown value).
  final GradebookResult? result;

  final Map<String, GradebookCell> _byAssignment;

  /// The cell of [assignmentId], or null when the server sent none.
  GradebookCell? cellFor(String assignmentId) => _byAssignment[assignmentId];
}

/// A gradebook page: the columns, the passing grade and one page of students.
final class Gradebook {
  const Gradebook({
    required this.offeringId,
    required this.passingGrade,
    required this.assignments,
    required this.students,
  });

  final String offeringId;
  final double passingGrade;
  final List<GradebookAssignment> assignments;
  final Paged<GradebookStudent> students;
}
