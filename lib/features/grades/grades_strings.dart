/// Fixed texts of the grades feature.
abstract final class GradesStrings {
  static const String myGradesTitle = 'My grades';
  static const String noGrades = 'No published grades yet.';
  static const String noFeedback = 'No feedback';

  // The grade editor and publishing (TA, Lecturer)
  static const String statusDraft = 'Draft';
  static const String statusPublished = 'Published';
  static const String notGraded = 'Not graded';
  static const String grade = 'Grade';
  static const String editGrade = 'Edit grade';
  static const String markLabel = 'Mark';
  static const String feedbackLabel = 'Feedback (optional)';
  static const String save = 'Save';
  static const String saving = 'Saving…';
  static const String cancel = 'Cancel';
  static const String saved = 'Grade saved.';
  static const String publishedLocked =
      'Published grades can only be changed by the Course Director.';
  static const String publish = 'Publish';
  static const String publishAll = 'Publish all drafts';
  static const String publishAllTitle = 'Publish all drafts?';
  static const String countAgain = 'Count the drafts again';
  static const String noDrafts = 'There are no draft grades to publish.';
  static const String markOutOfRange = 'The mark is outside the allowed range.';
  static const String markPrecision = 'At most 2 decimal places';

  // Course Director: editing a published grade
  static const String editPublishedTitle = 'Edit published grade';
  static const String onlyPublishedEditable =
      'Only published grades can be edited.';
  static const String nothingChanged = 'Change the mark or the feedback first.';
  static const String gradeUpdated = 'Grade updated.';
  static const String clearFeedbackHelp =
      'Clear this field to remove the feedback.';
  static const String feedbackEditLabel = 'Feedback';

  /// The reason "Publish all drafts" is disabled while grades are missing.
  static String ungradedReason(int count, {required bool atLeast}) {
    final what = count == 1 ? '1 submission has' : '$count submissions have';
    return '${atLeast ? 'At least ' : ''}$what no grade yet. '
        'Grade every submission, then publish all.';
  }

  static String markRange(String max) => 'Must be between 0 and $max';

  static String _grades(int n) => n == 1 ? '1 draft grade' : '$n draft grades';

  /// "Publish 3 draft grades? Students will see them." With a bounded count
  /// that hit its limit: "Publish at least 3 draft grades? ...".
  static String publishAllMessage(int count, {required bool atLeast}) =>
      'Publish ${atLeast ? 'at least ' : ''}${_grades(count)}? '
      'Students will see them.';

  /// "Published 3 grades." (from the server's `publishedCount`).
  static String publishedCount(int n) =>
      n == 1 ? 'Published 1 grade.' : 'Published $n grades.';
}
