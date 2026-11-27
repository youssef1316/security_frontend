import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';
import '../../domain/entities/student_grade.dart';
import '../../grades_providers.dart';

part 'my_grades_view_model.g.dart';

/// The page size of the grades list.
const int gradesPageSize = 20;

/// The student's published grades, one page at a time.
@riverpod
class MyGradesViewModel extends _$MyGradesViewModel {
  int _request = 0;

  @override
  Future<Paged<StudentGrade>> build() => _load(1);

  Future<Paged<StudentGrade>> _load(int page) async {
    final result = await ref.read(listMyGradesProvider)(
      page: page,
      pageSize: gradesPageSize,
    );
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<void> goToPage(int page) async {
    if (page < 1) return;
    final request = ++_request;
    state = const AsyncLoading<Paged<StudentGrade>>();
    final next = await AsyncValue.guard(() => _load(page));
    if (!ref.mounted || request != _request) return;
    state = next;
  }
}
