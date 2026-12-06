import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../courses_providers.dart';
import '../../domain/bounded_paging.dart';
import '../../domain/entities/course_material.dart';

part 'materials_view_model.g.dart';

/// All the materials of one offering, newest first. The list is grouped by
/// week on the page, so every page is read (a bounded scan of at most
/// [boundedMaxPages] pages of [boundedPageSize]).
@riverpod
class MaterialsViewModel extends _$MaterialsViewModel {
  @override
  Future<List<CourseMaterial>> build(String offeringId) async {
    final result = await scanPages<CourseMaterial>(
      (page, size) => ref.read(listMaterialsProvider)(
        offeringId,
        page: page,
        pageSize: size,
      ),
    );
    return switch (result) {
      Ok(:final value) => List<CourseMaterial>.unmodifiable(value),
      Err(:final failure) => throw failure,
    };
  }
}
