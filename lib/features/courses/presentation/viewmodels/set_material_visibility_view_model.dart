import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../courses_providers.dart';
import 'delete_state.dart';
import 'materials_view_model.dart';

part 'set_material_visibility_view_model.g.dart';

/// Hides a material from students, or shows it again (staff only). A second
/// call while one runs is ignored. On success, and on a `404` (already gone),
/// the list is reloaded.
@riverpod
class SetMaterialVisibilityViewModel extends _$SetMaterialVisibilityViewModel {
  @override
  DeleteState build(String offeringId) => const DeleteState();

  /// Returns true when the server accepted the change.
  Future<bool> setHidden(String materialId, {required bool hidden}) async {
    if (state.busy) return false;
    state = const DeleteState(busy: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(setMaterialVisibilityProvider)(
        offeringId,
        materialId,
        hidden: hidden,
      );
      if (!ref.mounted) return false;
      switch (result) {
        case Ok():
          state = const DeleteState();
          ref.invalidate(materialsViewModelProvider(offeringId));
          return true;
        case Err(:final failure):
          state = DeleteState(errorMessage: failure.userMessage);
          if (failure is NotFoundFailure) {
            ref.invalidate(materialsViewModelProvider(offeringId));
          }
          return false;
      }
    } finally {
      link.close();
    }
  }
}
