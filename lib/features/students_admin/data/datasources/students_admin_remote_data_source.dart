import 'package:dio/dio.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/enrolment_status.dart';
import '../models/students_admin_dtos.dart';
import '../models/students_admin_request_dtos.dart';

/// The five `/api/students-admin/*` routes.
class StudentsAdminRemoteDataSource {
  StudentsAdminRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Paged<AdminOfferingDto>> offerings({int? page, int? pageSize}) async {
    final response = await _dio.get<Object?>(
      ApiPaths.studentsAdminOfferings(page: page, pageSize: pageSize),
    );
    return Paged.fromJson(
      asJsonObject(response.data),
      AdminOfferingDto.fromJson,
    );
  }

  Future<Paged<EnrolmentDto>> enrolments(
    String offeringId, {
    EnrolmentStatus? status,
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.studentsAdminEnrolments(
        offeringId,
        status: status?.apiName,
        page: page,
        pageSize: pageSize,
      ),
    );
    return Paged.fromJson(asJsonObject(response.data), EnrolmentDto.fromJson);
  }

  Future<Paged<StudentLookupEntryDto>> students({
    String? query,
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.studentsAdminStudents(q: query, page: page, pageSize: pageSize),
    );
    return Paged.fromJson(
      asJsonObject(response.data),
      StudentLookupEntryDto.fromJson,
    );
  }

  /// The `201` body is not read: nothing in the app needs it, and a body that
  /// cannot be read must not turn a created enrolment into an error.
  Future<void> enrol(String offeringId, String studentId) async {
    await _dio.post<Object?>(
      ApiPaths.studentsAdminEnrolments(offeringId),
      data: EnrolStudentRequestDto(studentId: studentId).toJson(),
    );
  }

  /// The `200` body is not read (see [enrol]): the list reloads.
  Future<void> changeStatus(String enrolmentId, EnrolmentStatus status) async {
    await _dio.patch<Object?>(
      ApiPaths.studentsAdminEnrolment(enrolmentId),
      data: ChangeEnrolmentStatusRequestDto.fromStatus(status).toJson(),
    );
  }
}
