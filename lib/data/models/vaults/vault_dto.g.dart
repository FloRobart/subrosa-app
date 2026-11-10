// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vault_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_VaultDto _$VaultDtoFromJson(Map<String, dynamic> json) => _VaultDto(
  id: json['id'] as String,
  userId: (json['user_id'] as num).toInt(),
  name: json['name'] as String,
  sizeBytes: (json['size_bytes'] as num).toInt(),
  contentSha256: json['content_sha256'] as String,
  version: (json['version'] as num).toInt(),
  createdAt: json['created_at'] as String,
  updatedAt: json['updated_at'] as String,
);

Map<String, dynamic> _$VaultDtoToJson(_VaultDto instance) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'name': instance.name,
  'size_bytes': instance.sizeBytes,
  'content_sha256': instance.contentSha256,
  'version': instance.version,
  'created_at': instance.createdAt,
  'updated_at': instance.updatedAt,
};
