import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/validators.dart';
import '../../announcements_providers.dart';
import '../../domain/announcement_rules.dart';
import 'announcement_form_view_model.dart' show AnnouncementFormState;
import 'global_announcements_view_model.dart';

part 'global_announcement_form_view_model.g.dart';

/// Posts a global announcement (System Admin only): `POST /api/announcements/
/// global` with exactly `{title, body}`. It shares the state class of the
/// offering form. On success both global lists (the full list and the newest
/// three) load again.
@riverpod
class GlobalAnnouncementFormViewModel
    extends _$GlobalAnnouncementFormViewModel {
  @override
  AnnouncementFormState build() => const AnnouncementFormState();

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
      final result = await ref.read(createGlobalAnnouncementProvider)(
        title: cleanTitle,
        body: cleanBody,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok(:final value):
          state = AnnouncementFormState(created: value);
          _reloadLists();
        case Err(:final failure):
          state = _failed(failure);
      }
    } finally {
      link.close();
    }
  }

  /// Clears the server error of one field (`title` or `body`) when the user
  /// changes that field.
  void clearFieldError(String field) {
    if (state.submitting) return;
    switch (field) {
      case 'title' when state.titleError != null:
        state = state.copyWith(titleError: null);
      case 'body' when state.bodyError != null:
        state = state.copyWith(bodyError: null);
    }
  }

  void _reloadLists() {
    final full = globalAnnouncementsViewModelProvider;
    if (ref.exists(full)) unawaited(ref.read(full.notifier).reload());
    ref.invalidate(latestAnnouncementsViewModelProvider);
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
