import 'dart:typed_data';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/ui/widgets/file_pick_field.dart';
import '../../domain/entities/submission.dart';
import '../../domain/entities/upload_file.dart';
import '../../submissions_providers.dart';
import '../../submissions_strings.dart';
import 'assignment_attempts_view_model.dart';

part 'submit_view_model.freezed.dart';
part 'submit_view_model.g.dart';

@freezed
abstract class SubmitState with _$SubmitState {
  const factory SubmitState({
    /// True from the press of Submit until the answer. Submit is disabled.
    @Default(false) bool uploading,

    /// 0 to 1, from `onSendProgress`.
    @Default(0.0) double progress,

    /// A message for under the file field (upload codes, 413, local checks).
    String? fileError,

    /// A general message (429, 403, 404, network, server, completed course).
    String? errorMessage,

    /// The `201` receipt of the last upload.
    Submission? receipt,
  }) = _SubmitState;
}

/// Uploads one file for one assignment. One instance per (offering,
/// assignment).
@riverpod
class SubmitViewModel extends _$SubmitViewModel {
  @override
  SubmitState build(String offeringId, String assignmentId) =>
      const SubmitState();

  /// Sends [file]. [readOnly] is true for a completed enrolment: then nothing
  /// is sent (the server would answer 403 anyway).
  ///
  /// A second call while an upload runs is ignored (double-submit guard).
  Future<void> submit(UploadFile? file, {required bool readOnly}) async {
    if (state.uploading) return;
    if (readOnly) {
      state = state.copyWith(errorMessage: SubmissionsStrings.completed);
      return;
    }
    if (file == null) {
      state = state.copyWith(
        fileError: codeMessages['upload.file_required'],
        errorMessage: null,
        receipt: null,
      );
      return;
    }
    // UX-only checks (the server checks everything again).
    final localError = checkPickedFile(
      name: file.name,
      size: file.size,
      hasBytes: true,
    );
    if (localError != null) {
      state = state.copyWith(
        fileError: localError,
        errorMessage: null,
        receipt: null,
      );
      return;
    }

    state = state.copyWith(
      uploading: true,
      progress: 0,
      fileError: null,
      errorMessage: null,
      receipt: null,
    );
    // Keep this state alive if the user leaves the page mid-upload, so the
    // guard above still holds when they come back.
    final link = ref.keepAlive();
    try {
      Uint8List? bytes;
      try {
        bytes = await file.readBytes();
      } on Object {
        bytes = null;
      }
      if (!ref.mounted) return;
      final readError = bytes == null
          ? SubmissionsStrings.readFailed
          : checkPickedFile(
              name: file.name,
              size: bytes.length,
              hasBytes: true,
            );
      if (bytes == null || readError != null) {
        state = state.copyWith(uploading: false, fileError: readError);
        return;
      }
      final result = await ref.read(submitAssignmentProvider)(
        offeringId: offeringId,
        assignmentId: assignmentId,
        filename: file.name,
        bytes: bytes,
        onProgress: (sent, total) {
          if (!ref.mounted || total <= 0) return;
          state = state.copyWith(progress: (sent / total).clamp(0.0, 1.0));
        },
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok(:final value):
          state = state.copyWith(uploading: false, progress: 1, receipt: value);
          // The new attempt shows in the list.
          ref.invalidate(assignmentAttemptsViewModelProvider(assignmentId));
        case Err(:final failure):
          state = _failed(failure);
      }
    } finally {
      link.close();
    }
  }

  SubmitState _failed(Failure failure) {
    // Only an upload code (400 upload.*, 413) goes under the file field, and
    // only as the fixed message of that code, never as server text.
    final fieldMessage =
        failure is ValidationFailure &&
            (failure.code?.startsWith('upload.') ?? false)
        ? messageFor(failure, 'file')
        : null;
    return state.copyWith(
      uploading: false,
      progress: 0,
      fileError: fieldMessage,
      errorMessage: fieldMessage == null ? failure.userMessage : null,
    );
  }
}
