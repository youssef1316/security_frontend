import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/course_material.dart';

part 'material_dto.freezed.dart';
part 'material_dto.g.dart';

/// One item of `GET /api/offerings/{id}/materials`:
/// `{id, offeringId, title, contentType, sizeBytes, sha256, visibleFrom,
/// createdAt, isHidden, weekNumber}`.
@freezed
abstract class MaterialDto with _$MaterialDto {
  const MaterialDto._();

  const factory MaterialDto({
    required String id,
    required String offeringId,
    required String title,
    required String contentType,
    required int sizeBytes,
    required String sha256,
    String? visibleFrom,
    required String createdAt,
    @Default(false) bool isHidden,
    int? weekNumber,
  }) = _MaterialDto;

  factory MaterialDto.fromJson(Map<String, dynamic> json) =>
      _$MaterialDtoFromJson(json);

  CourseMaterial toEntity() => CourseMaterial(
    id: id,
    offeringId: offeringId,
    title: title,
    contentType: contentType,
    sizeBytes: sizeBytes,
    sha256: sha256,
    visibleFrom: visibleFrom == null ? null : parseApiDateTime(visibleFrom!),
    createdAt: parseApiDateTime(createdAt),
    isHidden: isHidden,
    weekNumber: weekNumber,
  );
}
