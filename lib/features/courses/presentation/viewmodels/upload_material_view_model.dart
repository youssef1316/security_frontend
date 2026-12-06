import 'dart:typed_data';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/ui/widgets/file_pick_field.dart';
import '../../../../core/validation/validators.dart';
import '../../../submissions/domain/entities/upload_file.dart';
import '../../../submissions/submissions_strings.dart';
import '../../courses_providers.dart';
import '../../domain/material_rules.dart';
import 'materials_view_model.dart';

part 'upload_material_view_model.freezed.dart';
part 'upload_material_view_model.g.dart';

@freezed
abstract class UploadMaterialState with _$UploadMaterialState {
  const factory UploadMaterialState({
    /// True from the press of Upload until the answer. Upload is disabled.
    @Default(false) bool uploading,

    /// 0 to 1, from `onSendProgress`.
    @Default(0.0) double progress,
    String? titleError,
    String? visibleFromError,

    /// Under the file field (upload codes, 413, local checks).
    String? fileError,

    /// A general message (429, 403, 404, network, server).
    String? errorMessage,

    /// True after a `201`: the dialog closes and the list was reloaded.
    @Default(false) bool uploaded,
  }) = _UploadMaterialState;
}

/// Uploads one material to one offering (staff only).
@riverpod
class UploadMaterialViewModel extends _$UploadMaterialViewModel {
  @override
  UploadMaterialState build(String offeringId) => const UploadMaterialState();

  /// Sends [file] with the optional [title], [visibleFrom] and [week], and
  /// the [hidden] flag. A second call
  /// while an upload runs is ignored (double-submit guard).
  Future<void> upload({
    required String? title,
    required DateTime? visibleFrom,
    required UploadFile? file,
    bool hidden = false,
    int? week,
  }) async {
    if (state.uploading) return;
    final cleanTitle = title?.trim() ?? '';
    final titleError = Validators.maxLen(cleanTitle, materialTitleMaxLength);
    final localFileError = file == null
        ? codeMessages['upload.file_required']
        : checkPickedFile(name: file.name, size: file.size, hasBytes: true);
    if (titleError != null || localFileError != null || file == null) {
      state = state.copyWith(
        titleError: titleError,
        visibleFromError: null,
        fileError: localFileError,
        errorMessage: null,
        uploaded: false,
      );
      return;
    }

    state = state.copyWith(
      uploading: true,
      progress: 0,
      titleError: null,
      visibleFromError: null,
      fileError: null,
      errorMessage: null,
      uploaded: false,
    );
    // Keep the state alive if the dialog closes mid-upload, so the guard holds.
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
      final result = await ref.read(uploadMaterialProvider)(
        offeringId,
        title: cleanTitle.isEmpty ? null : cleanTitle,
        visibleFrom: visibleFrom?.toUtc(),
        hidden: hidden,
        week: week,
        filename: file.name,
        bytes: bytes,
        onProgress: (sent, total) {
          if (!ref.mounted || total <= 0) return;
          state = state.copyWith(progress: (sent / total).clamp(0.0, 1.0));
        },
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok():
          state = state.copyWith(uploading: false, progress: 1, uploaded: true);
          ref.invalidate(materialsViewModelProvider(offeringId));
        case Err(:final failure):
          state = _failed(failure);
      }
    } finally {
      link.close();
    }
  }

  /// Clears the error of one field ([field] is `title`, `visibleFrom` or
  /// `file`) when the user changes that field. A field that still shows a
  /// server error makes `FormState.validate()` fail, so Upload would do
  /// nothing.
  void clearFieldError(String field) {
    if (state.uploading) return;
    switch (field) {
      case 'title' when state.titleError != null:
        state = state.copyWith(titleError: null);
      case 'visibleFrom' when state.visibleFromError != null:
        state = state.copyWith(visibleFromError: null);
      case 'file' when state.fileError != null:
        state = state.copyWith(fileError: null);
    }
  }

  UploadMaterialState _failed(Failure failure) {
    String? file;
    String? title;
    String? visible;
    if (failure is ValidationFailure) {
      if (failure.code?.startsWith('upload.') ?? false) {
        file = messageFor(failure, 'file');
      } else {
        title = messageFor(failure, 'title');
        visible = messageFor(failure, 'visibleFrom');
      }
    }
    final hasField = file != null || title != null || visible != null;
    return state.copyWith(
      uploading: false,
      progress: 0,
      fileError: file,
      titleError: title,
      visibleFromError: visible,
      errorMessage: hasField ? null : failure.userMessage,
    );
  }
}
