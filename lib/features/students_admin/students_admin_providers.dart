import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/students_admin_remote_data_source.dart';
import 'data/repositories/students_admin_repository_impl.dart';
import 'domain/repositories/students_admin_repository.dart';
import 'domain/usecases/change_enrolment_status.dart';
import 'domain/usecases/enrol_student.dart';
import 'domain/usecases/find_admin_offering.dart';
import 'domain/usecases/list_admin_offerings.dart';
import 'domain/usecases/list_enrolments.dart';
import 'domain/usecases/search_students.dart';

part 'students_admin_providers.g.dart';

@riverpod
StudentsAdminRemoteDataSource studentsAdminRemoteDataSource(Ref ref) =>
    StudentsAdminRemoteDataSource(ref.watch(dioProvider));

@riverpod
StudentsAdminRepository studentsAdminRepository(Ref ref) =>
    StudentsAdminRepositoryImpl(
      ref.watch(studentsAdminRemoteDataSourceProvider),
    );

@riverpod
ListAdminOfferings listAdminOfferings(Ref ref) =>
    ListAdminOfferings(ref.watch(studentsAdminRepositoryProvider));

@riverpod
FindAdminOffering findAdminOffering(Ref ref) =>
    FindAdminOffering(ref.watch(studentsAdminRepositoryProvider));

@riverpod
ListEnrolments listEnrolments(Ref ref) =>
    ListEnrolments(ref.watch(studentsAdminRepositoryProvider));

@riverpod
SearchStudents searchStudents(Ref ref) =>
    SearchStudents(ref.watch(studentsAdminRepositoryProvider));

@riverpod
EnrolStudent enrolStudent(Ref ref) =>
    EnrolStudent(ref.watch(studentsAdminRepositoryProvider));

@riverpod
ChangeEnrolmentStatus changeEnrolmentStatus(Ref ref) =>
    ChangeEnrolmentStatus(ref.watch(studentsAdminRepositoryProvider));
