import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/auth/session_controller.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/validators.dart';
import '../../../courses/presentation/viewmodels/offering_summary_provider.dart';
import '../../director_providers.dart';
import '../../director_strings.dart';
import '../../domain/director_rules.dart';
import '../../domain/entities/offering_input.dart';
import 'directed_offerings_view_model.dart';

part 'create_offering_view_model.freezed.dart';
part 'create_offering_view_model.g.dart';

@freezed
abstract class CreateOfferingState with _$CreateOfferingState {
  const factory CreateOfferingState({
    /// True from the press of Create until the answer. Create is disabled.
    @Default(false) bool submitting,
    String? academicYearError,
    String? termError,
    String? startDateError,
    String? endDateError,

    /// A general message (403, 404, 409, 429, network, server).
    String? errorMessage,

    /// True after `201`: the page goes back to the directed offerings.
    @Default(false) bool created,
  }) = _CreateOfferingState;
}

/// Creates an offering of one course (`POST /api/courses/{courseId}/
/// offerings`). After `201` the session is read again, because the server
/// gave the director a course-scoped role on the new offering (D54) and the
/// offering pages decide the Course Director behaviour from it.
@riverpod
class CreateOfferingViewModel extends _$CreateOfferingViewModel {
  @override
  CreateOfferingState build(String courseId) => const CreateOfferingState();

  /// Checks the fields (early feedback only, the server checks again) and
  /// sends them. The dates are calendar dates (UTC midnight). A second call
  /// while a save runs is ignored.
  Future<void> submit({
    required String academicYear,
    required String? term,
    required DateTime? startDate,
    required DateTime? endDate,
  }) async {
    if (state.submitting) return;
    final year = academicYear.trim();
    final yearError = Validators.academicYear(year);
    final termError = term == null || !offeringTerms.contains(term)
        ? DirectorStrings.termRequired
        : null;
    final startError = startDate == null ? DirectorStrings.dateRequired : null;
    var endError = endDate == null ? DirectorStrings.dateRequired : null;
    if (startDate != null && endDate != null && endDate.isBefore(startDate)) {
      endError = DirectorStrings.endBeforeStart;
    }
    if (yearError != null ||
        termError != null ||
        startError != null ||
        endError != null ||
        term == null ||
        startDate == null ||
        endDate == null) {
      state = CreateOfferingState(
        academicYearError: yearError,
        termError: termError,
        startDateError: startError,
        endDateError: endError,
      );
      return;
    }
    final input = OfferingInput(
      academicYear: year,
      term: term,
      startDate: startDate,
      endDate: endDate,
    );
    state = const CreateOfferingState(submitting: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(createOfferingProvider)(courseId, input);
      if (!ref.mounted) return;
      switch (result) {
        case Ok():
          state = const CreateOfferingState(created: true);
          ref.invalidate(directedOfferingsViewModelProvider);
          ref.invalidate(offeringSummaryProvider);
          await ref.read(sessionControllerProvider.notifier).refresh();
        case Err(:final failure):
          state = _failed(failure);
      }
    } finally {
      link.close();
    }
  }

  CreateOfferingState _failed(Failure failure) {
    if (failure is ConflictFailure) {
      return const CreateOfferingState(
        errorMessage: DirectorStrings.offeringExists,
      );
    }
    if (failure is NotFoundFailure) {
      return const CreateOfferingState(
        errorMessage: DirectorStrings.courseNotFound,
      );
    }
    String? year;
    String? term;
    String? start;
    String? end;
    if (failure is ValidationFailure) {
      year = messageFor(failure, 'academicYear');
      term = messageFor(failure, 'term');
      start = messageFor(failure, 'startDate');
      end = messageFor(failure, 'endDate');
    }
    final hasField =
        year != null || term != null || start != null || end != null;
    return CreateOfferingState(
      academicYearError: year,
      termError: term,
      startDateError: start,
      endDateError: end,
      errorMessage: hasField ? null : failure.userMessage,
    );
  }
}
