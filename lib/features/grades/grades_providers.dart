import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/grade_remote_data_source.dart';
import 'data/repositories/grade_repository_impl.dart';
import 'domain/repositories/grade_repository.dart';
import 'domain/usecases/edit_published_grade.dart';
import 'domain/usecases/list_my_grades.dart';
import 'domain/usecases/publish_all_grades.dart';
import 'domain/usecases/publish_grade.dart';
import 'domain/usecases/save_grade_draft.dart';

part 'grades_providers.g.dart';

@riverpod
GradeRemoteDataSource gradeRemoteDataSource(Ref ref) =>
    GradeRemoteDataSource(ref.watch(dioProvider));

@riverpod
GradeRepository gradeRepository(Ref ref) =>
    GradeRepositoryImpl(ref.watch(gradeRemoteDataSourceProvider));

@riverpod
ListMyGrades listMyGrades(Ref ref) =>
    ListMyGrades(ref.watch(gradeRepositoryProvider));

@riverpod
SaveGradeDraft saveGradeDraft(Ref ref) =>
    SaveGradeDraft(ref.watch(gradeRepositoryProvider));

@riverpod
PublishGrade publishGrade(Ref ref) =>
    PublishGrade(ref.watch(gradeRepositoryProvider));

@riverpod
PublishAllGrades publishAllGrades(Ref ref) =>
    PublishAllGrades(ref.watch(gradeRepositoryProvider));

@riverpod
EditPublishedGrade editPublishedGrade(Ref ref) =>
    EditPublishedGrade(ref.watch(gradeRepositoryProvider));
