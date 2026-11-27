import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/validators.dart';
import '../../announcements_providers.dart';
import '../../domain/announcement_rules.dart';
import '../../domain/entities/announcement.dart';
import 'offering_announcements_view_model.dart';

part 'announcement_form_view_model.freezed.dart';
part 'announcement_form_view_model.g.dart';

@freezed
abstract class AnnouncementFormState with _$AnnouncementFormState {
  const factory AnnouncementFormState({
    /// True from the press of Post until the answer. Post is disabled.
    @Default(false) bool submitting,
    String? titleError,
    String? bodyError,

    /// A general message (403, 404, 429, network, server).
    String? errorMessage,

    /// The new announcement (`201`): the dialog closes.
    Announcement? created,
  }) = _AnnouncementFormState;
}

/// Posts an announcement to one offering (staff only).
@riverpod
class AnnouncementFormViewModel extends _$AnnouncementFormViewModel {
  @override
  AnnouncementFormState build(String offeringId) =>
      const AnnouncementFormState();

  /// Checks the fields (early feedback only) and posts. A second call while a
  /// post runs is ignored.
  Future<void> submit({required String title, required String body}) async {
    if (state.submitting) return;
    final cleanTitle = title.trim();
    final cleanBody = body.trim();
    final titleError =
        Validators.required(cleanTitle, 'Title') ??
        Validators.maxLen(cleanTitle, announcementTitleMaxLength);
    final bodyError =
        Validators.required(cleanBody, 'Message') ??
        Validators.maxLen(cleanBody, announcementBodyMaxLength);
    if (titleError != null || bodyError != null) {
      state = state.copyWith(
        titleError: titleError,
        bodyError: bodyError,
        errorMessage: null,
        created: null,
      );
      return;
    }
    state = const AnnouncementFormState(submitting: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(createOfferingAnnouncementProvider)(
        offeringId,
        title: cleanTitle,
        body: cleanBody,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok(:final value):
          state = AnnouncementFormState(created: value);
          ref.invalidate(offeringAnnouncementsViewModelProvider(offeringId));
        case Err(:final failure):
          state = _failed(failure);
      }
    } finally {
      link.close();
    }
  }

  /// Clears the server error of one field ([field] is `title` or `body`) when
  /// the user changes that field. A field that still shows a server error
  /// makes `FormState.validate()` fail, so Post would do nothing.
  void clearFieldError(String field) {
    if (state.submitting) return;
    switch (field) {
      case 'title' when state.titleError != null:
        state = state.copyWith(titleError: null);
      case 'body' when state.bodyError != null:
        state = state.copyWith(bodyError: null);
    }
  }

  AnnouncementFormState _failed(Failure failure) {
    String? title;
    String? body;
    if (failure is ValidationFailure) {
      title = messageFor(failure, 'title');
      body = messageFor(failure, 'body');
    }
    final hasField = title != null || body != null;
    return AnnouncementFormState(
      titleError: title,
      bodyError: body,
      errorMessage: hasField ? null : failure.userMessage,
    );
  }
}
