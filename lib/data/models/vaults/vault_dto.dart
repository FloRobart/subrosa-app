import 'package:freezed_annotation/freezed_annotation.dart';

part 'vault_dto.freezed.dart';
part 'vault_dto.g.dart';

/// Metadata of a vault as returned by subrosa-api.
@freezed
abstract class VaultDto with _$VaultDto {
  const factory VaultDto({
    required String id,
    @JsonKey(name: 'user_id') required int userId,
    required String name,
    @JsonKey(name: 'size_bytes') required int sizeBytes,
    @JsonKey(name: 'content_sha256') required String contentSha256,
    required int version,
    @JsonKey(name: 'created_at') required String createdAt,
    @JsonKey(name: 'updated_at') required String updatedAt,
  }) = _VaultDto;

  factory VaultDto.fromJson(Map<String, dynamic> json) =>
      _$VaultDtoFromJson(json);
}
