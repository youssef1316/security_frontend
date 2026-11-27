import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/user_session.dart';

part 'session_dto.freezed.dart';
part 'session_dto.g.dart';

/// One item of `GET /api/me/sessions`.
@freezed
abstract class SessionDto with _$SessionDto {
  const SessionDto._();

  const factory SessionDto({
    required String id,
    String? ipAddress,
    String? userAgent,
    required String createdAt,
    required String lastSeenAt,
    required String expiresAt,
    @Default(false) bool isCurrent,
  }) = _SessionDto;

  factory SessionDto.fromJson(Map<String, dynamic> json) =>
      _$SessionDtoFromJson(json);

  UserSession toEntity() => UserSession(
    id: id,
    ipAddress: ipAddress,
    userAgent: userAgent,
    createdAt: parseApiDateTime(createdAt),
    lastSeenAt: parseApiDateTime(lastSeenAt),
    expiresAt: parseApiDateTime(expiresAt),
    isCurrent: isCurrent,
  );
}
