import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/bulk_publish_result.dart';

part 'bulk_publish_result_dto.freezed.dart';
part 'bulk_publish_result_dto.g.dart';

/// `{assignmentId, publishedCount, submissionIds}`.
@freezed
abstract class BulkPublishResultDto with _$BulkPublishResultDto {
  const BulkPublishResultDto._();

  const factory BulkPublishResultDto({
    required String assignmentId,
    required int publishedCount,
    @Default(<String>[]) List<String> submissionIds,
  }) = _BulkPublishResultDto;

  factory BulkPublishResultDto.fromJson(Map<String, dynamic> json) =>
      _$BulkPublishResultDtoFromJson(json);

  BulkPublishResult toEntity() => BulkPublishResult(
    assignmentId: assignmentId,
    publishedCount: publishedCount,
    submissionIds: List.unmodifiable(submissionIds),
  );
}
