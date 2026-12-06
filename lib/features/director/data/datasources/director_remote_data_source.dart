import 'package:dio/dio.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../../../courses/data/paged_mapping.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/offering_input.dart';
import '../../domain/entities/staff.dart';
import '../models/director_dtos.dart';
import '../models/director_request_dtos.dart';

/// The Course Director's routes: departments, create course and offering,
/// the D98 assignment list, offering staff and the staff directory. The
/// directed offerings list lives in the courses data source.
class DirectorRemoteDataSource {
  DirectorRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<DepartmentDto>> departments() async {
    final response = await _dio.get<Object?>(ApiPaths.departments);
    final data = response.data;
    if (data is! List<dynamic>) {
      throw const FormatException('Unexpected response');
    }
    return [
      for (final item in data)
        DepartmentDto.fromJson((item as Map<dynamic, dynamic>).cast()),
    ];
  }

  Future<CourseDto> createCourse(CourseInput input) async {
    final response = await _dio.post<Object?>(
      ApiPaths.courses,
      data: CourseRequestDto.fromInput(input).toJson(),
    );
    return CourseDto.fromJson(asJsonObject(response.data));
  }

  /// The `201` body is not read: nothing in the app needs it, and a body that
  /// cannot be read must not turn a created offering into an error.
  Future<void> createOffering(String courseId, OfferingInput input) async {
    await _dio.post<Object?>(
      ApiPaths.courseOfferings(courseId),
      data: OfferingRequestDto.fromInput(input).toJson(),
    );
  }

  /// `PATCH /api/director/offerings/{offeringId}/passing-grade`. The body of
  /// the answer is not read.
  Future<void> setPassingGrade(String offeringId, double passingGrade) async {
    await _dio.patch<Object?>(
      ApiPaths.directorOfferingPassingGrade(offeringId),
      data: PassingGradeRequestDto(passingGrade).toJson(),
    );
  }

  Future<Paged<DirectorAssignmentDto>> assignments(
    String offeringId, {
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.directorOfferingAssignments(
        offeringId,
        page: page,
        pageSize: pageSize,
      ),
    );
    return Paged.fromJson(
      asJsonObject(response.data),
      DirectorAssignmentDto.fromJson,
    );
  }

  Future<List<StaffMemberDto>> staff(String offeringId) async {
    final response = await _dio.get<Object?>(
      ApiPaths.offeringStaff(offeringId),
    );
    final data = response.data;
    if (data is! List<dynamic>) {
      throw const FormatException('Unexpected response');
    }
    return [
      for (final item in data)
        StaffMemberDto.fromJson((item as Map<dynamic, dynamic>).cast()),
    ];
  }

  /// The `201` body is not read (see [createOffering]).
  Future<void> assignStaff(
    String offeringId,
    StaffAssignmentInput input,
  ) async {
    await _dio.post<Object?>(
      ApiPaths.offeringStaff(offeringId),
      data: StaffAssignmentRequestDto.fromInput(input).toJson(),
    );
  }

  Future<void> endStaffAssignment(
    String offeringId,
    String userId,
    StaffRole role,
  ) async {
    await _dio.delete<Object?>(
      ApiPaths.offeringStaffMember(offeringId, userId, role.apiName),
    );
  }

  Future<Paged<StaffDirectoryEntryDto>> staffDirectory({
    required StaffRole role,
    String? query,
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.staffDirectory(
        role: role.apiName,
        q: query,
        page: page,
        pageSize: pageSize,
      ),
    );
    return Paged.fromJson(
      asJsonObject(response.data),
      StaffDirectoryEntryDto.fromJson,
    );
  }
}
