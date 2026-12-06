import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/director_remote_data_source.dart';
import 'data/repositories/director_repository_impl.dart';
import 'domain/repositories/director_repository.dart';
import 'domain/usecases/assign_staff.dart';
import 'domain/usecases/create_course.dart';
import 'domain/usecases/create_offering.dart';
import 'domain/usecases/end_staff_assignment.dart';
import 'domain/usecases/find_director_assignment.dart';
import 'domain/usecases/list_departments.dart';
import 'domain/usecases/list_director_assignments.dart';
import 'domain/usecases/list_offering_staff.dart';
import 'domain/usecases/search_staff_directory.dart';
import 'domain/usecases/set_passing_grade.dart';

part 'director_providers.g.dart';

@riverpod
DirectorRemoteDataSource directorRemoteDataSource(Ref ref) =>
    DirectorRemoteDataSource(ref.watch(dioProvider));

@riverpod
DirectorRepository directorRepository(Ref ref) =>
    DirectorRepositoryImpl(ref.watch(directorRemoteDataSourceProvider));

@riverpod
ListDepartments listDepartments(Ref ref) =>
    ListDepartments(ref.watch(directorRepositoryProvider));

@riverpod
CreateCourse createCourse(Ref ref) =>
    CreateCourse(ref.watch(directorRepositoryProvider));

@riverpod
CreateOffering createOffering(Ref ref) =>
    CreateOffering(ref.watch(directorRepositoryProvider));

@riverpod
SetPassingGrade setPassingGrade(Ref ref) =>
    SetPassingGrade(ref.watch(directorRepositoryProvider));

@riverpod
ListDirectorAssignments listDirectorAssignments(Ref ref) =>
    ListDirectorAssignments(ref.watch(directorRepositoryProvider));

@riverpod
FindDirectorAssignment findDirectorAssignment(Ref ref) =>
    FindDirectorAssignment(ref.watch(directorRepositoryProvider));

@riverpod
ListOfferingStaff listOfferingStaff(Ref ref) =>
    ListOfferingStaff(ref.watch(directorRepositoryProvider));

@riverpod
AssignStaff assignStaff(Ref ref) =>
    AssignStaff(ref.watch(directorRepositoryProvider));

@riverpod
EndStaffAssignment endStaffAssignment(Ref ref) =>
    EndStaffAssignment(ref.watch(directorRepositoryProvider));

@riverpod
SearchStaffDirectory searchStaffDirectory(Ref ref) =>
    SearchStaffDirectory(ref.watch(directorRepositoryProvider));
