import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/auth/role.dart';
import '../../../../core/auth/session_controller.dart';
import '../../../../core/auth/session_state.dart';
import '../../../../core/error/result.dart';
import '../../courses_providers.dart';
import '../../domain/entities/offering_summary.dart';

part 'offering_summary_provider.g.dart';

/// Whether the signed-in user is a Course Director of [offeringId] (a
/// course-scoped `CourseDirector` row, D54). A Course Director is never staff
/// or a student on the same offering (D44), so this alone decides the director
/// behaviour of the offering pages. UX only: the server checks every request.
@riverpod
bool offeringDirector(Ref ref, String offeringId) => ref.watch(
  sessionControllerProvider.select(
    (s) =>
        s is SessionSignedIn &&
        s.user.rolesIn(offeringId).contains(Role.courseDirector),
  ),
);

/// The offering header data for the offering pages. There is no "get one
/// offering" route, so the offering is found again in the list the user came
/// from: the directed list for a Course Director of it, the staff list when
/// the user is a TA or Lecturer on it, the student list otherwise. The search
/// is bounded (10 pages of 100). A missing offering ends as a
/// `NotFoundFailure`.
@riverpod
Future<OfferingSummary> offeringSummary(Ref ref, String offeringId) async {
  // Only the "is staff here" and "is director here" answers are watched, so a
  // session refresh that changes nothing does not reload the header.
  final director = ref.watch(offeringDirectorProvider(offeringId));
  final staff = ref.watch(
    sessionControllerProvider.select(
      (s) =>
          s is SessionSignedIn &&
          s.user
              .rolesIn(offeringId)
              .any((r) => r == Role.ta || r == Role.lecturer),
    ),
  );
  final result = await ref.watch(findOfferingSummaryProvider)(
    offeringId,
    staff: staff,
    director: director && !staff,
  );
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}
