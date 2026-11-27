import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../submissions/presentation/viewmodels/assignment_submissions_view_model.dart';
import '../../grades_providers.dart';
import '../../grades_strings.dart';

part 'grade_publish_view_model.freezed.dart';
part 'grade_publish_view_model.g.dart';

@freezed
abstract class GradePublishState with _$GradePublishState {
  const factory GradePublishState({
    /// True while a publish request runs. Every Publish button is disabled.
    @Default(false) bool busy,

    /// The result for the user: a fixed text, or "Published N grades." with
    /// N from the server's `publishedCount`. Null before the first publish.
    String? message,

    /// True when [message] is an error.
    @Default(false) bool isError,

    /// Counts the messages, so the page reacts to two equal messages in a row.
    @Default(0) int messageId,

    /// The `publishedCount` of the last "publish all" (null otherwise).
    int? publishedCount,
  }) = _GradePublishState;
}

/// Publishes grades of one assignment (Lecturer only): one row, or every
/// draft. Only a Lecturer's page uses it, and the server checks the role.
@riverpod
class GradePublishViewModel extends _$GradePublishViewModel {
  @override
  GradePublishState build(String offeringId, String assignmentId) =>
      const GradePublishState();

  /// `POST .../submissions/{submissionId}/grade/publish`. A second call while
  /// a publish runs is ignored.
  Future<void> publishOne(String submissionId) async {
    if (state.busy) return;
    state = state.copyWith(busy: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(publishGradeProvider)(
        offeringId,
        submissionId,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok():
          _done(GradesStrings.gradePublished);
        case Err(:final failure):
          _failed(failure);
      }
    } finally {
      link.close();
    }
  }

  /// `POST .../assignments/{assignmentId}/grades/publish`. A second call while
  /// a publish runs is ignored.
  Future<void> publishAll() async {
    if (state.busy) return;
    state = state.copyWith(busy: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(publishAllGradesProvider)(
        offeringId,
        assignmentId,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok(:final value):
          _done(
            GradesStrings.publishedCount(value.publishedCount),
            publishedCount: value.publishedCount,
          );
        case Err(:final failure):
          _failed(failure);
      }
    } finally {
      link.close();
    }
  }

  void _done(String message, {int? publishedCount}) {
    state = GradePublishState(
      message: message,
      messageId: state.messageId + 1,
      publishedCount: publishedCount,
    );
    reloadSubmissions(ref, offeringId, assignmentId);
  }

  void _failed(Failure failure) {
    state = GradePublishState(
      message: failure.userMessage,
      isError: true,
      messageId: state.messageId + 1,
    );
    // The list may be stale: the grade was published already, or is gone.
    if (failure is ConflictFailure || failure is NotFoundFailure) {
      reloadSubmissions(ref, offeringId, assignmentId);
    }
  }
}
