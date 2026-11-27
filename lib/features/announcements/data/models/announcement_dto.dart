import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/announcement.dart';

part 'announcement_dto.freezed.dart';
part 'announcement_dto.g.dart';

/// `{id, offeringId, title, body, authorName, publishedAt}`.
@freezed
abstract class AnnouncementDto with _$AnnouncementDto {
  const AnnouncementDto._();

  const factory AnnouncementDto({
    required String id,
    String? offeringId,
    required String title,
    required String body,
    String? authorName,
    required String publishedAt,
  }) = _AnnouncementDto;

  factory AnnouncementDto.fromJson(Map<String, dynamic> json) =>
      _$AnnouncementDtoFromJson(json);

  Announcement toEntity() => Announcement(
    id: id,
    offeringId: offeringId,
    title: title,
    body: body,
    authorName: authorName,
    publishedAt: parseApiDateTime(publishedAt),
  );
}
