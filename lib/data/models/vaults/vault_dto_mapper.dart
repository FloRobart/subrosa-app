import 'package:subrosa_app/data/models/vaults/vault_dto.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';

extension VaultDtoMapper on VaultDto {
  RemoteVault toDomain() {
    return RemoteVault(
      id: id,
      name: name,
      sizeBytes: sizeBytes,
      contentSha256: contentSha256,
      version: version,
      createdAt: DateTime.parse(createdAt),
      updatedAt: DateTime.parse(updatedAt),
    );
  }
}
