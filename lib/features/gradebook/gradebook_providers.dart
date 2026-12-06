import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/gradebook_remote_data_source.dart';
import 'data/repositories/gradebook_repository_impl.dart';
import 'domain/repositories/gradebook_repository.dart';
import 'domain/usecases/get_gradebook.dart';

part 'gradebook_providers.g.dart';

@riverpod
GradebookRemoteDataSource gradebookRemoteDataSource(Ref ref) =>
    GradebookRemoteDataSource(ref.watch(dioProvider));

@riverpod
GradebookRepository gradebookRepository(Ref ref) =>
    GradebookRepositoryImpl(ref.watch(gradebookRemoteDataSourceProvider));

@riverpod
GetGradebook getGradebook(Ref ref) =>
    GetGradebook(ref.watch(gradebookRepositoryProvider));
