import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../../grades/domain/entities/submission_grade.dart';
import '../../domain/entities/draft_count.dart';
import '../../domain/entities/staff_submission.dart';
import '../../submissions_providers.dart';

part 'assignment_submissions_view_model.g.dart';

/// The page size of the staff submissions table.
const int submissionsPageSize = 20;

/// The submissions of one assignment (with their grades), one page at a time.
@riverpod
class AssignmentSubmissionsViewModel extends _$AssignmentSubmissionsViewModel {
  int _request = 0;
  int _page = 1;

  @override
  Future<Paged<StaffSubmission>> build(
    String offeringId,
    String assignmentId,
  ) => _load(1);

  Future<Paged<StaffSubmission>> _load(int page) async {
    final result = await ref.read(listAssignmentSubmissionsProvider)(
      offeringId,
      assignmentId,
      page: page,
      pageSize: submissionsPageSize,
    );
    switch (result) {
      case Ok(:final value):
        _page = value.page;
        return value;
      case Err(:final failure):
        throw failure;
    }
  }

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    await _reloadPage(page);
  }

  /// Loads the current page again (after a grade changed). The old rows stay
  /// visible while it loads, and the table stays on the same page.
  Future<void> reload() => _reloadPage(_page);

  /// Puts a grade the server just answered (with its NEW etag) into its row,
  /// without a request. Does nothing while the table is not loaded.
  void replaceGrade(SubmissionGrade grade) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      Paged<StaffSubmission>(
        items: List<StaffSubmission>.unmodifiable([
          for (final s in current.items)
            if (s.id == grade.submissionId) s.withGrade(grade) else s,
        ]),
        page: current.page,
        pageSize: current.pageSize,
        totalCount: current.totalCount,
        totalPages: current.totalPages,
      ),
    );
  }

  Future<void> _reloadPage(int page) async {
    final request = ++_request;
    state = const AsyncLoading<Paged<StaffSubmission>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}

/// How many drafts the assignment has (a bounded scan). Only a Lecturer's page
/// watches this, because only a Lecturer can publish.
@riverpod
class DraftCountViewModel extends _$DraftCountViewModel {
  @override
  Future<DraftCount> build(String offeringId, String assignmentId) => _count();

  Future<DraftCount> _count() async {
    final result = await ref.read(countDraftGradesProvider)(
      offeringId,
      assignmentId,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  /// Counts again, right before the confirm dialog, so the dialog states the
  /// current number. Returns null when the count failed (the state is then an
  /// error).
  Future<DraftCount?> recount() async {
    state = const AsyncLoading<DraftCount>();
    final next = await AsyncValue.guard(_count);
    if (!ref.mounted) return null;
    state = next;
    return next.value;
  }
}

/// Reloads the table (on the page it is on) and the draft count after a grade
/// changed. Nothing happens for a table that is not open.
void reloadSubmissions(Ref ref, String offeringId, String assignmentId) {
  final table = assignmentSubmissionsViewModelProvider(
    offeringId,
    assignmentId,
  );
  if (ref.exists(table)) unawaited(ref.read(table.notifier).reload());
  final count = draftCountViewModelProvider(offeringId, assignmentId);
  if (ref.exists(count)) ref.invalidate(count);
}
