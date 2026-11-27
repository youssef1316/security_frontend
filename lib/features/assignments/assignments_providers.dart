import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/assignment_remote_data_source.dart';
import 'data/repositories/assignment_repository_impl.dart';
import 'domain/repositories/assignment_repository.dart';
import 'domain/usecases/create_assignment.dart';
import 'domain/usecases/find_assignment.dart';
import 'domain/usecases/list_assignments.dart';
import 'domain/usecases/update_assignment.dart';

part 'assignments_providers.g.dart';

@riverpod
AssignmentRemoteDataSource assignmentRemoteDataSource(Ref ref) =>
    AssignmentRemoteDataSource(ref.watch(dioProvider));

@riverpod
AssignmentRepository assignmentRepository(Ref ref) =>
    AssignmentRepositoryImpl(ref.watch(assignmentRemoteDataSourceProvider));

@riverpod
ListAssignments listAssignments(Ref ref) =>
    ListAssignments(ref.watch(assignmentRepositoryProvider));

@riverpod
FindAssignment findAssignment(Ref ref) =>
    FindAssignment(ref.watch(assignmentRepositoryProvider));

@riverpod
CreateAssignment createAssignment(Ref ref) =>
    CreateAssignment(ref.watch(assignmentRepositoryProvider));

@riverpod
UpdateAssignment updateAssignment(Ref ref) =>
    UpdateAssignment(ref.watch(assignmentRepositoryProvider));

/// The current time. Pages ask this instead of `DateTime.now()`, so a test can
/// fix the time (the late warning and the Overdue chip are only hints: the
/// server decides `isLate`).
typedef Clock = DateTime Function();

@riverpod
Clock clock(Ref ref) => DateTime.now;
