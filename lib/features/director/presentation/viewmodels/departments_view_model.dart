import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../director_providers.dart';
import '../../domain/entities/department.dart';

part 'departments_view_model.g.dart';

/// The departments with their programmes (`GET /api/departments`), for the
/// create course form.
@riverpod
Future<List<Department>> departments(Ref ref) async {
  final result = await ref.watch(listDepartmentsProvider)();
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}
