import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/submission_remote_data_source.dart';
import 'data/repositories/submission_repository_impl.dart';
import 'domain/repositories/submission_repository.dart';
import 'domain/usecases/count_draft_grades.dart';
import 'domain/usecases/list_assignment_attempts.dart';
import 'domain/usecases/list_assignment_submissions.dart';
import 'domain/usecases/list_my_submissions.dart';
import 'domain/usecases/submit_assignment.dart';

part 'submissions_providers.g.dart';

@riverpod
SubmissionRemoteDataSource submissionRemoteDataSource(Ref ref) =>
    SubmissionRemoteDataSource(ref.watch(dioProvider));

@riverpod
SubmissionRepository submissionRepository(Ref ref) =>
    SubmissionRepositoryImpl(ref.watch(submissionRemoteDataSourceProvider));

@riverpod
ListMySubmissions listMySubmissions(Ref ref) =>
    ListMySubmissions(ref.watch(submissionRepositoryProvider));

@riverpod
ListAssignmentAttempts listAssignmentAttempts(Ref ref) =>
    ListAssignmentAttempts(ref.watch(submissionRepositoryProvider));

@riverpod
SubmitAssignment submitAssignment(Ref ref) =>
    SubmitAssignment(ref.watch(submissionRepositoryProvider));

@riverpod
ListAssignmentSubmissions listAssignmentSubmissions(Ref ref) =>
    ListAssignmentSubmissions(ref.watch(submissionRepositoryProvider));

@riverpod
CountDraftGrades countDraftGrades(Ref ref) =>
    CountDraftGrades(ref.watch(submissionRepositoryProvider));
