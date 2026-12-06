import '../../core/error/failure.dart';
import '../../core/error/failure_messages.dart';
import 'domain/entities/enrolment_status.dart';

/// Fixed texts of the Students Admin feature. None of them comes from the
/// server.
abstract final class StudentsAdminStrings {
  // Student accounts (the System Admin's user screens, for students only)
  static const String accountsTitle = 'Student accounts';
  static const String createAccount = 'Create student account';
  static const String noAccounts = 'No student accounts found.';
  static const String accountTitle = 'Student account';
  static const String backToAccounts = 'All student accounts';
  static const String createdAsStudent =
      'The account is created with the Student role.';
  static const String accountCreated = 'Student account created.';

  // Offerings
  static const String offeringsTitle = 'Offerings';
  static const String noOfferings = 'There are no offerings yet.';
  static const String enrolments = 'Enrolments';

  // Enrolments page
  static const String enrolmentsTitle = 'Enrolments';
  static const String backToOfferings = 'All offerings';
  static const String noEnrolments = 'No enrolments to show.';
  static const String filterLabel = 'Filter by status';
  static const String filterAll = 'All';
  static const String enrolStudent = 'Enrol a student';
  static const String changeStatus = 'Change status';
  static const String completedLocked = 'A completed enrolment cannot change.';
  static const String statusChanged = 'Status changed.';
  static const String changeStatusTitle = 'Change status?';
  static const String completedWarning =
      'A completed enrolment cannot be changed again.';

  // Enrol dialog
  static const String enrolDialogTitle = 'Enrol a student';
  static const String searchLabel = 'Search by name or university ID';
  static const String noPeople = 'No one found.';
  static const String chooseStudent = 'Choose a student from the list.';
  static const String selected = 'Selected';
  static const String enrol = 'Enrol';
  static const String enrolling = 'Enrolling…';
  static const String enrolled = 'Student enrolled.';
  static const String cancel = 'Cancel';
  static const String searchTooLong = 'Use at most 100 characters.';
  static const String searchControlChars =
      'The search text must not contain control characters.';

  // Codes
  static const String selfGrading =
      'This person is staff on this offering and cannot be enrolled.';
  static const String alreadyEnrolled =
      'This student already has an enrolment on this offering (any status).';

  /// "Change Alice from Active to Withdrawn?" (the name is server text and is
  /// shown as `Text` only).
  static String changeStatusMessage(
    String name,
    EnrolmentStatus from,
    EnrolmentStatus to,
  ) => 'Change $name from ${from.label} to ${to.label}?';

  /// The menu item for a move.
  static String moveTo(EnrolmentStatus status) => 'Move to ${status.label}';
}

/// The fixed message of a failed Students Admin action. Two codes have a text
/// of their own here; the other codes (`enrolment.invalid_transition`,
/// `enrolment.student_not_eligible`, `student.target_not_found`) use the core
/// messages and any other failure its generic message. Never server text.
String studentsAdminMessage(Failure failure) {
  if (failure is ConflictFailure) {
    switch (failure.code) {
      case 'enrolment.self_grading':
        return StudentsAdminStrings.selfGrading;
      case 'enrolment.exists':
        return StudentsAdminStrings.alreadyEnrolled;
    }
  }
  return failure.userMessage;
}
