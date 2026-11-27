import '../../../grades/domain/entities/submission_grade.dart';

/// A submission as TA, Lecturer and Course Director see it, with its grade
/// (draft or published) or none. Names, file names and the university id are
/// server text: only ever shown with `Text`. There is no storage key.
final class StaffSubmission {
  const StaffSubmission({
    required this.id,
    required this.assignmentId,
    required this.studentId,
    required this.studentName,
    required this.attemptNo,
    required this.originalFilename,
    required this.contentType,
    required this.sizeBytes,
    required this.sha256,
    required this.submittedAt,
    required this.isLate,
    this.studentUniversityId,
    this.grade,
  });

  final String id;
  final String assignmentId;
  final String studentId;
  final String studentName;
  final String? studentUniversityId;
  final int attemptNo;
  final String originalFilename;
  final String contentType;
  final int sizeBytes;
  final String sha256;
  final DateTime submittedAt;

  /// Decided by the server clock.
  final bool isLate;

  /// Null when there is no grade yet.
  final SubmissionGrade? grade;

  /// The same submission with another grade (after a Course Director edit).
  StaffSubmission withGrade(SubmissionGrade? grade) => StaffSubmission(
    id: id,
    assignmentId: assignmentId,
    studentId: studentId,
    studentName: studentName,
    studentUniversityId: studentUniversityId,
    attemptNo: attemptNo,
    originalFilename: originalFilename,
    contentType: contentType,
    sizeBytes: sizeBytes,
    sha256: sha256,
    submittedAt: submittedAt,
    isLate: isLate,
    grade: grade,
  );
}
