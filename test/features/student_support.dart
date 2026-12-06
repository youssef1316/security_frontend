import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/network/paged.dart';
import 'package:frontend/core/ui/app_theme.dart';
import 'package:frontend/features/announcements/announcements_providers.dart';
import 'package:frontend/features/announcements/announcements_routes.dart';
import 'package:frontend/features/announcements/domain/entities/announcement.dart';
import 'package:frontend/features/announcements/domain/repositories/offering_announcement_repository.dart';
import 'package:frontend/features/assignments/assignments_providers.dart';
import 'package:frontend/features/assignments/assignments_routes.dart';
import 'package:frontend/features/assignments/domain/entities/assignment.dart';
import 'package:frontend/features/assignments/domain/entities/assignment_input.dart';
import 'package:frontend/features/assignments/domain/repositories/assignment_repository.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';
import 'package:frontend/features/courses/courses_providers.dart';
import 'package:frontend/features/director/director_providers.dart';
import 'package:frontend/features/director/director_routes.dart';
import 'package:frontend/features/director/domain/repositories/director_repository.dart';
import 'package:frontend/features/courses/courses_routes.dart';
import 'package:frontend/features/courses/domain/entities/course_material.dart';
import 'package:frontend/features/courses/domain/entities/offering_summary.dart';
import 'package:frontend/features/courses/domain/repositories/material_repository.dart';
import 'package:frontend/features/courses/domain/repositories/offering_repository.dart';
import 'package:frontend/features/gradebook/domain/entities/gradebook.dart';
import 'package:frontend/features/gradebook/domain/repositories/gradebook_repository.dart';
import 'package:frontend/features/gradebook/gradebook_providers.dart';
import 'package:frontend/features/gradebook/gradebook_routes.dart';
import 'package:frontend/features/grades/domain/entities/bulk_publish_result.dart';
import 'package:frontend/features/grades/domain/entities/grade_edit.dart';
import 'package:frontend/features/grades/domain/entities/grade_input.dart';
import 'package:frontend/features/grades/domain/entities/student_grade.dart';
import 'package:frontend/features/grades/domain/entities/submission_grade.dart';
import 'package:frontend/features/grades/domain/repositories/grade_repository.dart';
import 'package:frontend/features/grades/grades_providers.dart';
import 'package:frontend/features/grades/grades_routes.dart';
import 'package:frontend/features/submissions/domain/entities/staff_submission.dart';
import 'package:frontend/features/submissions/domain/entities/submission.dart';
import 'package:frontend/features/submissions/domain/repositories/submission_repository.dart';
import 'package:frontend/features/submissions/submissions_providers.dart';
import 'package:frontend/features/submissions/submissions_routes.dart';
import 'package:go_router/go_router.dart';

import '../core/ui/support.dart';
import '../support/fakes.dart';
import '../support/harness.dart';
import 'director/director_support.dart';

// ---------------------------------------------------------------- builders

OfferingSummary offering(
  String id, {
  String code = 'CS101',
  String title = 'Intro to Security',
  String year = '2026/27',
  String term = 'Autumn',
  bool readOnly = false,
  List<String> roles = const [],
  double passingGrade = 50,
  List<OfferingWeek> weeks = const [],
}) => OfferingSummary(
  offeringId: id,
  courseId: 'c-$id',
  courseCode: code,
  courseTitle: title,
  academicYear: year,
  term: term,
  startDate: DateTime.utc(2026, 9, 1),
  endDate: DateTime.utc(2027, 1, 15),
  passingGrade: passingGrade,
  weekCount: 12,
  weeks: weeks,
  readOnly: readOnly,
  // Staff offerings carry no enrolment status.
  enrolmentStatus: roles.isNotEmpty
      ? null
      : (readOnly ? 'Completed' : 'Active'),
  roles: roles,
);

CourseMaterial material(
  String id, {
  String offeringId = 'o1',
  String title = 'Lecture 1',
  String sha256 =
      'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789',
  int size = 2048,
  bool isHidden = false,
  int? week,
  DateTime? visibleFrom,
}) => CourseMaterial(
  id: id,
  offeringId: offeringId,
  title: title,
  contentType: 'application/pdf',
  sizeBytes: size,
  sha256: sha256,
  createdAt: DateTime.utc(2026, 10, 2, 9),
  isHidden: isHidden,
  weekNumber: week,
  visibleFrom: visibleFrom,
);

Assignment assignment(
  String id, {
  String offeringId = 'o1',
  String title = 'Essay',
  String? instructions = 'Write 500 words.',
  DateTime? dueAt,
  double maxMark = 100,
  bool isGraded = false,
  double? weight,
  int? week,
}) => Assignment(
  id: id,
  offeringId: offeringId,
  title: title,
  instructions: instructions,
  dueAt: dueAt ?? DateTime.utc(2026, 12, 1, 12),
  maxMark: maxMark,
  isGraded: isGraded,
  weightPercent: weight,
  weekNumber: week,
  createdAt: DateTime.utc(2026, 10, 1),
  updatedAt: DateTime.utc(2026, 10, 1),
);

Submission submission(
  String id, {
  String offeringId = 'o1',
  String assignmentId = 'a1',
  String assignmentTitle = 'Essay',
  int attempt = 1,
  String filename = 'essay.pdf',
  bool isLate = false,
  int size = 4096,
}) => Submission(
  id: id,
  offeringId: offeringId,
  assignmentId: assignmentId,
  assignmentTitle: assignmentTitle,
  attemptNo: attempt,
  originalFilename: filename,
  contentType: 'application/pdf',
  sizeBytes: size,
  sha256: '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
  submittedAt: DateTime.utc(2026, 11, 20, 8, 30),
  isLate: isLate,
);

SubmissionGrade submissionGrade(
  String submissionId, {
  double mark = 80,
  GradeStatus status = GradeStatus.draft,
  String? feedback,
  String etag = '"1"',
}) => SubmissionGrade(
  id: 'g-$submissionId',
  submissionId: submissionId,
  mark: mark,
  feedback: feedback,
  status: status,
  updatedAt: DateTime.utc(2026, 11, 21, 9),
  releasedAt: status == GradeStatus.published
      ? DateTime.utc(2026, 11, 22, 9)
      : null,
  etag: etag,
);

StaffSubmission staffSubmission(
  String id, {
  String assignmentId = 'a1',
  String studentName = 'Alice Student',
  String? universityId = 'U1001',
  int attempt = 1,
  String filename = 'essay.pdf',
  bool isLate = false,
  SubmissionGrade? grade,
  String? studentId,
}) => StaffSubmission(
  id: id,
  assignmentId: assignmentId,
  studentId: studentId ?? 'st-$id',
  studentName: studentName,
  studentUniversityId: universityId,
  attemptNo: attempt,
  originalFilename: filename,
  contentType: 'application/pdf',
  sizeBytes: 4096,
  sha256: '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
  submittedAt: DateTime.utc(2026, 11, 20, 8, 30),
  isLate: isLate,
  grade: grade,
);

StudentGrade grade(
  String id, {
  String title = 'Essay',
  int attempt = 1,
  double mark = 85.5,
  double maxMark = 100,
  String? feedback = 'Well done.',
}) => StudentGrade(
  submissionId: id,
  offeringId: 'o1',
  assignmentId: 'a-$id',
  assignmentTitle: title,
  attemptNo: attempt,
  mark: mark,
  maxMark: maxMark,
  feedback: feedback,
  releasedAt: DateTime.utc(2026, 11, 25, 10),
);

Announcement announcement(int n, {String? body, String? offeringId = 'o1'}) =>
    Announcement(
      id: 'an$n',
      offeringId: offeringId,
      title: 'Notice $n',
      body: body ?? 'Body $n',
      authorName: 'Dr. Author',
      publishedAt: DateTime.utc(2026, 11, n),
    );

// ------------------------------------------------------------------ fakes

/// Cuts [all] into the requested page, like the server does.
Paged<T> slice<T>(List<T> all, int? page, int? pageSize) {
  final size = pageSize ?? 20;
  final number = page ?? 1;
  final totalPages = all.isEmpty ? 0 : (all.length + size - 1) ~/ size;
  final start = (number - 1) * size;
  final items = start >= all.length
      ? <T>[]
      : all.sublist(start, (start + size).clamp(0, all.length));
  return Paged<T>(
    items: items,
    page: number,
    pageSize: size,
    totalCount: all.length,
    totalPages: totalPages,
  );
}

class FakeOfferingRepository implements OfferingRepository {
  FakeOfferingRepository({
    this.student = const [],
    this.staff = const [],
    this.directed = const [],
    this.failure,
  });

  List<OfferingSummary> student;
  List<OfferingSummary> staff;
  List<OfferingSummary> directed;
  Failure? failure;

  /// `student 1 100`, `staff 2 100`, ...
  final List<String> calls = [];

  Result<Paged<OfferingSummary>> _answer(
    String kind,
    List<OfferingSummary> all,
    int? page,
    int? pageSize,
  ) {
    calls.add('$kind $page $pageSize');
    final f = failure;
    return f != null ? Err(f) : Ok(slice(all, page, pageSize));
  }

  @override
  Future<Result<Paged<OfferingSummary>>> listStudentOfferings({
    int? page,
    int? pageSize,
  }) async => _answer('student', student, page, pageSize);

  @override
  Future<Result<Paged<OfferingSummary>>> listStaffOfferings({
    int? page,
    int? pageSize,
  }) async => _answer('staff', staff, page, pageSize);

  @override
  Future<Result<Paged<OfferingSummary>>> listDirectedOfferings({
    int? page,
    int? pageSize,
  }) async => _answer('directed', directed, page, pageSize);
}

class MaterialUploadCall {
  MaterialUploadCall(this.title, this.visibleFrom, this.filename, this.bytes);

  final String? title;
  final DateTime? visibleFrom;
  final String filename;
  final List<int> bytes;
  bool hidden = false;
  int? week;
}

class FakeMaterialRepository implements MaterialRepository {
  FakeMaterialRepository(this.items);

  List<CourseMaterial> items;
  final List<String> offeringIds = [];
  final List<MaterialUploadCall> uploads = [];
  final List<String> deleted = [];

  /// The `(materialId, hidden)` of every visibility change.
  final List<(String, bool)> visibility = [];

  /// The answer of `setVisibility`.
  Result<void> visibilityResult = const Ok<void>(null);

  /// Decides the answer of `upload`. The default accepts the file.
  Future<Result<CourseMaterial>> Function(
    MaterialUploadCall call,
    UploadProgress? progress,
  )?
  onUpload;

  /// The answer of `delete`.
  Result<void> deleteResult = const Ok<void>(null);

  @override
  Future<Result<Paged<CourseMaterial>>> list(
    String offeringId, {
    int? page,
    int? pageSize,
  }) async {
    offeringIds.add(offeringId);
    return Ok(slice(items, page, pageSize));
  }

  @override
  Future<Result<CourseMaterial>> upload(
    String offeringId, {
    String? title,
    DateTime? visibleFrom,
    bool hidden = false,
    int? week,
    required String filename,
    required Uint8List bytes,
    UploadProgress? onProgress,
  }) async {
    final call = MaterialUploadCall(title, visibleFrom, filename, bytes)
      ..hidden = hidden
      ..week = week;
    uploads.add(call);
    final handler = onUpload;
    if (handler != null) return handler(call, onProgress);
    final created = material(
      'm-new',
      offeringId: offeringId,
      title: title ?? filename,
      isHidden: hidden,
      week: week,
    );
    items = [created, ...items];
    return Ok(created);
  }

  @override
  Future<Result<void>> setVisibility(
    String offeringId,
    String materialId, {
    required bool hidden,
  }) async {
    visibility.add((materialId, hidden));
    if (visibilityResult is Ok<void>) {
      items = [
        for (final m in items)
          if (m.id == materialId)
            material(
              m.id,
              offeringId: m.offeringId,
              title: m.title,
              isHidden: hidden,
              week: m.weekNumber,
              visibleFrom: m.visibleFrom,
            )
          else
            m,
      ];
    }
    return visibilityResult;
  }

  @override
  Future<Result<void>> delete(String offeringId, String materialId) async {
    deleted.add(materialId);
    if (deleteResult is Ok<void>) {
      items = [
        for (final m in items)
          if (m.id != materialId) m,
      ];
    }
    return deleteResult;
  }
}

class FakeAssignmentRepository implements AssignmentRepository {
  FakeAssignmentRepository(this.items);

  List<Assignment> items;
  final List<int> pages = [];
  final List<AssignmentInput> created = [];
  final List<(String, AssignmentInput)> updated = [];

  /// The answer of `create` and `update` when it is not the default (accept).
  Failure? saveFailure;

  @override
  Future<Result<Paged<Assignment>>> list(
    String offeringId, {
    int? page,
    int? pageSize,
  }) async {
    pages.add(page ?? 1);
    return Ok(slice(items, page, pageSize));
  }

  Assignment _from(String id, String offeringId, AssignmentInput input) =>
      Assignment(
        id: id,
        offeringId: offeringId,
        title: input.title,
        instructions: input.instructions,
        dueAt: input.dueAt,
        maxMark: input.maxMark,
        isGraded: input.isGraded,
        weightPercent: input.weightPercent,
        weekNumber: input.weekNumber,
        createdAt: DateTime.utc(2026, 10, 1),
        updatedAt: DateTime.utc(2026, 11, 1),
      );

  @override
  Future<Result<Assignment>> create(
    String offeringId,
    AssignmentInput input,
  ) async {
    created.add(input);
    final failure = saveFailure;
    if (failure != null) return Err(failure);
    final a = _from('a-new', offeringId, input);
    items = [...items, a];
    return Ok(a);
  }

  @override
  Future<Result<Assignment>> update(
    String offeringId,
    String assignmentId,
    AssignmentInput input,
  ) async {
    updated.add((assignmentId, input));
    final failure = saveFailure;
    if (failure != null) return Err(failure);
    final a = _from(assignmentId, offeringId, input);
    items = [for (final x in items) x.id == assignmentId ? a : x];
    return Ok(a);
  }
}

class FakeOfferingAnnouncementRepository
    implements OfferingAnnouncementRepository {
  FakeOfferingAnnouncementRepository(this.items);

  List<Announcement> items;
  final List<(String, String)> created = [];
  final List<String> deleted = [];
  Result<void> deleteResult = const Ok<void>(null);

  /// The answer of `create` when it is not the default (accept).
  Failure? createFailure;

  @override
  Future<Result<Paged<Announcement>>> list(
    String offeringId, {
    int? page,
    int? pageSize,
  }) async => Ok(slice(items, page, pageSize));

  @override
  Future<Result<Announcement>> create(
    String offeringId, {
    required String title,
    required String body,
  }) async {
    created.add((title, body));
    final failure = createFailure;
    if (failure != null) return Err(failure);
    final a = Announcement(
      id: 'an-new',
      offeringId: offeringId,
      title: title,
      body: body,
      authorName: 'Me',
      publishedAt: DateTime.utc(2026, 11, 22),
    );
    items = [a, ...items];
    return Ok(a);
  }

  @override
  Future<Result<void>> delete(String offeringId, String announcementId) async {
    deleted.add(announcementId);
    if (deleteResult is Ok<void>) {
      items = [
        for (final a in items)
          if (a.id != announcementId) a,
      ];
    }
    return deleteResult;
  }
}

/// One `editPublished` call: the submission, the etag sent as `If-Match`, and
/// the changed fields.
class EditedGrade {
  EditedGrade(this.submissionId, this.etag, this.edit);

  final String submissionId;
  final String etag;
  final GradeEdit edit;
}

class SavedGrade {
  SavedGrade(this.submissionId, this.input);

  final String submissionId;
  final GradeInput input;
}

class FakeGradeRepository implements GradeRepository {
  /// [linked] (optional) is the submissions fake whose staff rows follow the
  /// grade changes, like the server does: a reload shows the new state.
  FakeGradeRepository(this.items, {this.linked});

  List<StudentGrade> items;
  final FakeSubmissionRepository? linked;
  final List<SavedGrade> saved = [];
  int publishAllCalls = 0;
  final List<EditedGrade> edited = [];

  /// Forces the answer of `editPublished` (for example `409
  /// grade.version_conflict`).
  Failure? editFailure;

  /// When set, `saveDraft` and `publishAll` wait for it first.
  Future<void>? gate;

  /// Forces the answer of `saveDraft` (for example `409 grade.published_locked`).
  Failure? saveFailure;
  Failure? publishAllFailure;

  @override
  Future<Result<Paged<StudentGrade>>> listMine({
    int? page,
    int? pageSize,
  }) async => Ok(slice(items, page, pageSize));

  void _setGrade(
    String submissionId,
    SubmissionGrade? Function(SubmissionGrade? old) change,
  ) {
    final repo = linked;
    if (repo == null) return;
    repo.staffItems = [
      for (final s in repo.staffItems)
        if (s.id == submissionId)
          staffSubmission(
            s.id,
            assignmentId: s.assignmentId,
            studentName: s.studentName,
            universityId: s.studentUniversityId,
            attempt: s.attemptNo,
            filename: s.originalFilename,
            isLate: s.isLate,
            studentId: s.studentId,
            grade: change(s.grade),
          )
        else
          s,
    ];
  }

  @override
  Future<Result<SubmissionGrade>> saveDraft(
    String offeringId,
    String submissionId,
    GradeInput input,
  ) async {
    saved.add(SavedGrade(submissionId, input));
    await gate;
    final failure = saveFailure;
    if (failure != null) return Err(failure);
    final grade = submissionGrade(
      submissionId,
      mark: input.mark,
      feedback: input.feedback,
    );
    _setGrade(submissionId, (_) => grade);
    return Ok(grade);
  }

  @override
  Future<Result<SubmissionGrade>> editPublished(
    String offeringId,
    String submissionId, {
    required String etag,
    required GradeEdit edit,
  }) async {
    edited.add(EditedGrade(submissionId, etag, edit));
    await gate;
    final failure = editFailure;
    if (failure != null) return Err(failure);
    // Like the server: a new etag on every save.
    final next = '"${edited.length + 100}"';
    late SubmissionGrade result;
    _setGrade(submissionId, (old) {
      final feedback = edit.feedback;
      result = submissionGrade(
        submissionId,
        mark: edit.mark ?? old?.mark ?? 0,
        feedback: feedback == null
            ? old?.feedback
            : (feedback.isEmpty ? null : feedback),
        status: GradeStatus.published,
        etag: next,
      );
      return result;
    });
    return Ok(result);
  }

  @override
  Future<Result<BulkPublishResult>> publishAll(
    String offeringId,
    String assignmentId,
  ) async {
    publishAllCalls++;
    await gate;
    final failure = publishAllFailure;
    if (failure != null) return Err(failure);
    final ids = <String>[];
    final repo = linked;
    if (repo != null) {
      for (final s in List.of(repo.staffItems)) {
        if (s.assignmentId == assignmentId && (s.grade?.isDraft ?? false)) {
          ids.add(s.id);
          _setGrade(
            s.id,
            (old) => submissionGrade(
              s.id,
              mark: old!.mark,
              feedback: old.feedback,
              status: GradeStatus.published,
            ),
          );
        }
      }
    }
    return Ok(
      BulkPublishResult(
        assignmentId: assignmentId,
        publishedCount: ids.length,
        submissionIds: ids,
      ),
    );
  }
}

class UploadCall {
  UploadCall(this.offeringId, this.assignmentId, this.filename, this.bytes);

  final String offeringId;
  final String assignmentId;
  final String filename;
  final List<int> bytes;
}

class FakeSubmissionRepository implements SubmissionRepository {
  FakeSubmissionRepository([List<Submission>? items]) : items = items ?? [];

  List<Submission> items;
  final List<UploadCall> uploads = [];

  /// The staff table rows (`listForAssignment`).
  List<StaffSubmission> staffItems = [];
  Failure? staffFailure;

  /// `1 100`, `2 100`, ... for every `listForAssignment` call.
  final List<String> staffCalls = [];

  /// Decides the answer of `submit`. The default accepts the file.
  Future<Result<Submission>> Function(
    UploadCall call,
    UploadProgress? progress,
  )?
  onSubmit;

  @override
  Future<Result<Paged<Submission>>> listMine({
    int? page,
    int? pageSize,
  }) async => Ok(slice(items, page, pageSize));

  @override
  Future<Result<Paged<StaffSubmission>>> listForAssignment(
    String offeringId,
    String assignmentId, {
    int? page,
    int? pageSize,
  }) async {
    staffCalls.add('$page $pageSize');
    final failure = staffFailure;
    if (failure != null) return Err(failure);
    return Ok(
      slice(
        [
          for (final s in staffItems)
            if (s.assignmentId == assignmentId) s,
        ],
        page,
        pageSize,
      ),
    );
  }

  @override
  Future<Result<Submission>> submit({
    required String offeringId,
    required String assignmentId,
    required String filename,
    required Uint8List bytes,
    UploadProgress? onProgress,
  }) async {
    final call = UploadCall(offeringId, assignmentId, filename, bytes);
    uploads.add(call);
    final handler = onSubmit;
    if (handler != null) return handler(call, onProgress);
    final created = submission(
      's-new',
      offeringId: offeringId,
      assignmentId: assignmentId,
      attempt: items.length + 1,
      filename: filename,
    );
    items = [created, ...items];
    return Ok(created);
  }
}

/// The gradebook repository over one [Gradebook] in memory: it cuts the
/// students into the requested page and records every request.
class FakeGradebookRepository implements GradebookRepository {
  FakeGradebookRepository({
    this.assignments = const [],
    this.students = const [],
  });

  List<GradebookAssignment> assignments;
  List<GradebookStudent> students;
  double passingGrade = 50;
  Failure? failure;

  /// `o1 1 25`, `o1 2 25`, ... for every request.
  final List<String> calls = [];

  @override
  Future<Result<Gradebook>> get(
    String offeringId, {
    int? page,
    int? pageSize,
  }) async {
    calls.add('$offeringId $page $pageSize');
    final f = failure;
    if (f != null) return Err(f);
    return Ok(
      Gradebook(
        offeringId: offeringId,
        passingGrade: passingGrade,
        assignments: assignments,
        students: slice(students, page, pageSize),
      ),
    );
  }
}

// ------------------------------------------------------------------- app

/// All the student routes, over fakes. Returns what the pages used.
class StudentApp {
  StudentApp({
    OfferingRepository? offerings,
    MaterialRepository? materials,
    AssignmentRepository? assignments,
    SubmissionRepository? submissions,
    GradeRepository? grades,
    OfferingAnnouncementRepository? offeringAnnouncements,
    DirectorRepository? director,
    GradebookRepository? gradebook,
    this.user,
    DateTime? now,
  }) : director = director ?? FakeDirectorRepository(),
       gradebook = gradebook ?? FakeGradebookRepository(),
       offerings = offerings ?? FakeOfferingRepository(),
       materials = materials ?? FakeMaterialRepository(const []),
       assignments = assignments ?? FakeAssignmentRepository(const []),
       submissions = submissions ?? FakeSubmissionRepository(),
       grades = grades ?? FakeGradeRepository(const []),
       offeringAnnouncements =
           offeringAnnouncements ??
           FakeOfferingAnnouncementRepository(const []),
       now = now ?? DateTime.utc(2026, 11, 22, 12);

  final OfferingRepository offerings;
  final MaterialRepository materials;
  final AssignmentRepository assignments;
  final SubmissionRepository submissions;
  final GradeRepository grades;
  final OfferingAnnouncementRepository offeringAnnouncements;
  final DirectorRepository director;
  final GradebookRepository gradebook;
  final AppUser? user;
  final DateTime now;

  /// The `/api/...` paths the pages asked the browser to download.
  final List<String> downloads = [];

  List<Override> get overrides => [
    sessionControllerProvider.overrideWith(
      () => FakeSessionController(
        SessionSignedIn(user ?? makeUser(global: {Role.student})),
      ),
    ),
    offeringRepositoryProvider.overrideWithValue(offerings),
    materialRepositoryProvider.overrideWithValue(materials),
    assignmentRepositoryProvider.overrideWithValue(assignments),
    submissionRepositoryProvider.overrideWithValue(submissions),
    gradeRepositoryProvider.overrideWithValue(grades),
    directorRepositoryProvider.overrideWithValue(director),
    gradebookRepositoryProvider.overrideWithValue(gradebook),
    offeringAnnouncementRepositoryProvider.overrideWithValue(
      offeringAnnouncements,
    ),
    announcementRepositoryProvider.overrideWithValue(
      FakeAnnouncementRepository(const []),
    ),
    fileDownloaderProvider.overrideWithValue(downloads.add),
    clockProvider.overrideWithValue(() => now),
  ];

  late GoRouter router;

  Future<void> pump(
    WidgetTester tester,
    String location, {
    double width = 1200,
    double height = 900,
    List<Override> extra = const [],
  }) async {
    setWindow(tester, width, height);
    // A fresh tree: a second pump in one test must not reuse the old scope.
    await tester.pumpWidget(const SizedBox.shrink());
    router = GoRouter(
      initialLocation: location,
      routes: [
        ...coursesRoutes,
        ...assignmentsRoutes,
        ...announcementsRoutes,
        ...submissionsRoutes,
        ...gradesRoutes,
        ...gradebookRoutes,
        ...directorRoutes,
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...overrides, ...extra],
        child: MaterialApp.router(
          theme: buildTheme(Brightness.light),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String get location => router.routeInformationProvider.value.uri.toString();

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
}

/// A user that teaches (TA or Lecturer) on [offeringId].
AppUser staffUser(String offeringId, {Role role = Role.lecturer}) =>
    makeUser(global: const {}, offering: [OfferingRole(offeringId, role)]);

/// The value of an `Ok`, or a failed test.
T okValue<T>(Result<T> result) => (result as Ok<T>).value;

/// The failure of an `Err`, or a failed test.
Failure errFailure<T>(Result<T> result) => (result as Err<T>).failure;
