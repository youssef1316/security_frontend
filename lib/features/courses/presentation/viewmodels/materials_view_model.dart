import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../courses_providers.dart';
import '../../domain/entities/course_material.dart';

part 'materials_view_model.g.dart';

/// The page size of the materials list.
const int materialsPageSize = 20;

/// The materials of one offering, newest first, one page at a time.
@riverpod
class MaterialsViewModel extends _$MaterialsViewModel {
  int _request = 0;

  @override
  Future<Paged<CourseMaterial>> build(String offeringId) => _load(1);

  Future<Paged<CourseMaterial>> _load(int page) async {
    final result = await ref.read(listMaterialsProvider)(
      offeringId,
      page: page,
      pageSize: materialsPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Paged<CourseMaterial>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
