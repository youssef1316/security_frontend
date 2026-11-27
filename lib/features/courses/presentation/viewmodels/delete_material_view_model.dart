import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../courses_providers.dart';
import 'delete_state.dart';
import 'materials_view_model.dart';

part 'delete_material_view_model.g.dart';

/// Soft-deletes materials of one offering (staff only). A second delete while
/// one runs is ignored. On success, and on a `404` (already gone), the list is
/// reloaded.
@riverpod
class DeleteMaterialViewModel extends _$DeleteMaterialViewModel {
  @override
  DeleteState build(String offeringId) => const DeleteState();

  Future<void> delete(String materialId) async {
    if (state.busy) return;
    state = const DeleteState(busy: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(deleteMaterialProvider)(
        offeringId,
        materialId,
      );
      if (!ref.mounted) return;
      switch (result) {
        case Ok():
          state = const DeleteState();
          ref.invalidate(materialsViewModelProvider(offeringId));
        case Err(:final failure):
          state = DeleteState(errorMessage: failure.userMessage);
          if (failure is NotFoundFailure) {
            ref.invalidate(materialsViewModelProvider(offeringId));
          }
      }
    } finally {
      link.close();
    }
  }
}
