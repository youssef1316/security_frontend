import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/validators.dart';
import '../../../courses/presentation/viewmodels/offering_summary_provider.dart';
import '../../director_providers.dart';
import 'directed_offerings_view_model.dart';

part 'passing_grade_view_model.freezed.dart';
part 'passing_grade_view_model.g.dart';

@freezed
abstract class PassingGradeState with _$PassingGradeState {
  const factory PassingGradeState({
    /// True from the press of Save until the answer. Save is disabled.
    @Default(false) bool submitting,
    String? passingGradeError,

    /// A general message (403, 404, 429, network, server).
    String? errorMessage,

    /// True after `204` or `200`: the dialog closes.
    @Default(false) bool saved,
  }) = _PassingGradeState;
}

/// Changes the passing grade of one directed offering
/// (`PATCH /api/director/offerings/{offeringId}/passing-grade`). After a save
/// the directed list and the offering header reload.
@riverpod
class PassingGradeViewModel extends _$PassingGradeViewModel {
  @override
  PassingGradeState build(String offeringId) => const PassingGradeState();

  /// Checks the number (early feedback only, the server checks again) and
  /// sends it. A second call while a save runs is ignored.
  Future<void> submit(String passingGradeText) async {
    if (state.submitting) return;
    final text = passingGradeText.trim();
    final error = Validators.passingGrade(text);
    if (error != null) {
      state = PassingGradeState(passingGradeError: error);
      return;
    }
    state = const PassingGradeState(submitting: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(setPassingGradeProvider)(
        offeringId,
        double.parse(text),
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok():
          state = const PassingGradeState(saved: true);
          ref.invalidate(directedOfferingsViewModelProvider);
          ref.invalidate(offeringSummaryProvider(offeringId));
        case Err(:final failure):
          state = _failed(failure);
      }
    } finally {
      link.close();
    }
  }

  /// Clears the server error of the field when the user edits it.
  void clearFieldError() {
    if (state.submitting || state.passingGradeError == null) return;
    state = state.copyWith(passingGradeError: null);
  }

  PassingGradeState _failed(Failure failure) {
    final field = failure is ValidationFailure
        ? messageFor(failure, 'passingGrade')
        : null;
    return PassingGradeState(
      passingGradeError: field,
      errorMessage: field == null ? failure.userMessage : null,
    );
  }
}
