import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import '../../core/utils/file_download.dart';
import 'data/datasources/course_remote_data_source.dart';
import 'data/repositories/material_repository_impl.dart';
import 'data/repositories/offering_repository_impl.dart';
import 'domain/repositories/material_repository.dart';
import 'domain/repositories/offering_repository.dart';
import 'domain/usecases/delete_material.dart';
import 'domain/usecases/find_offering_summary.dart';
import 'domain/usecases/list_directed_offerings.dart';
import 'domain/usecases/list_materials.dart';
import 'domain/usecases/list_staff_offerings.dart';
import 'domain/usecases/list_student_offerings.dart';
import 'domain/usecases/set_material_visibility.dart';
import 'domain/usecases/upload_material.dart';

part 'courses_providers.g.dart';

@riverpod
CourseRemoteDataSource courseRemoteDataSource(Ref ref) =>
    CourseRemoteDataSource(ref.watch(dioProvider));

@riverpod
OfferingRepository offeringRepository(Ref ref) =>
    OfferingRepositoryImpl(ref.watch(courseRemoteDataSourceProvider));

@riverpod
MaterialRepository materialRepository(Ref ref) =>
    MaterialRepositoryImpl(ref.watch(courseRemoteDataSourceProvider));

@riverpod
ListStudentOfferings listStudentOfferings(Ref ref) =>
    ListStudentOfferings(ref.watch(offeringRepositoryProvider));

@riverpod
ListStaffOfferings listStaffOfferings(Ref ref) =>
    ListStaffOfferings(ref.watch(offeringRepositoryProvider));

@riverpod
ListDirectedOfferings listDirectedOfferings(Ref ref) =>
    ListDirectedOfferings(ref.watch(offeringRepositoryProvider));

@riverpod
FindOfferingSummary findOfferingSummary(Ref ref) =>
    FindOfferingSummary(ref.watch(offeringRepositoryProvider));

@riverpod
ListMaterials listMaterials(Ref ref) =>
    ListMaterials(ref.watch(materialRepositoryProvider));

@riverpod
UploadMaterial uploadMaterial(Ref ref) =>
    UploadMaterial(ref.watch(materialRepositoryProvider));

@riverpod
SetMaterialVisibility setMaterialVisibility(Ref ref) =>
    SetMaterialVisibility(ref.watch(materialRepositoryProvider));

@riverpod
DeleteMaterial deleteMaterial(Ref ref) =>
    DeleteMaterial(ref.watch(materialRepositoryProvider));

/// Starts a browser download of an `/api/...` path. Tests replace it to check
/// the path. Every page that offers a file (materials, submissions) uses it.
typedef FileDownloader = void Function(String apiPath);

@riverpod
FileDownloader fileDownloader(Ref ref) => downloadViaBrowser;
