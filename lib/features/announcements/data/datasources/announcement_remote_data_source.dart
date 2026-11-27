import 'package:dio/dio.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../models/announcement_dto.dart';
import '../models/announcement_request_dto.dart';

class AnnouncementRemoteDataSource {
  AnnouncementRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Paged<AnnouncementDto>> listGlobal({int? page, int? pageSize}) async {
    final response = await _dio.get<Object?>(
      ApiPaths.globalAnnouncements(page: page, pageSize: pageSize),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Unexpected response');
    }
    return Paged.fromJson(data, AnnouncementDto.fromJson);
  }

  Future<Paged<AnnouncementDto>> listForOffering(
    String offeringId, {
    int? page,
    int? pageSize,
  }) async {
    final response = await _dio.get<Object?>(
      ApiPaths.offeringAnnouncements(
        offeringId,
        page: page,
        pageSize: pageSize,
      ),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Unexpected response');
    }
    return Paged.fromJson(data, AnnouncementDto.fromJson);
  }

  Future<AnnouncementDto> createForOffering(
    String offeringId, {
    required String title,
    required String body,
  }) async {
    final response = await _dio.post<Object?>(
      ApiPaths.offeringAnnouncements(offeringId),
      data: AnnouncementRequestDto(title: title, body: body).toJson(),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Unexpected response');
    }
    return AnnouncementDto.fromJson(data);
  }

  Future<void> deleteForOffering(
    String offeringId,
    String announcementId,
  ) async {
    await _dio.delete<Object?>(
      ApiPaths.offeringAnnouncement(offeringId, announcementId),
    );
  }

  /// `POST /api/announcements/global` (System Admin).
  Future<AnnouncementDto> createGlobal({
    required String title,
    required String body,
  }) async {
    final response = await _dio.post<Object?>(
      ApiPaths.globalAnnouncements(),
      data: AnnouncementRequestDto(title: title, body: body).toJson(),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Unexpected response');
    }
    return AnnouncementDto.fromJson(data);
  }

  /// `DELETE /api/announcements/global/{announcementId}` (System Admin).
  Future<void> deleteGlobal(String announcementId) async {
    await _dio.delete<Object?>(ApiPaths.globalAnnouncement(announcementId));
  }
}
