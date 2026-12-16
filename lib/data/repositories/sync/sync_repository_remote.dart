import 'dart:typed_data';

import 'package:subrosa_app/data/models/vaults/vault_dto.dart';
import 'package:subrosa_app/data/services/api/vaults/vault_api_client.dart';

/// Vaults stored on subrosa-api.
class SyncRepositoryRemote {
  const SyncRepositoryRemote({required this.vaultApiClient});

  final VaultApiClient vaultApiClient;

  Future<List<VaultDto>> getVaults() async {
    final vaults = await vaultApiClient.getVaults();
    return vaults.map(VaultDto.fromJson).toList();
  }

  Future<VaultDto> getVault(String id) async {
    return VaultDto.fromJson(await vaultApiClient.getVault(id));
  }

  Future<Uint8List> downloadContent(String id) {
    return vaultApiClient.downloadContent(id);
  }

  Future<VaultDto> createVault(String name, Uint8List bytes) async {
    return VaultDto.fromJson(await vaultApiClient.createVault(name, bytes));
  }

  /// Throws [VaultVersionConflictException] when the server no longer holds the bytes
  /// whose SHA-256 is [expectedContentSha256].
  Future<VaultDto> uploadContent(
    String id,
    Uint8List bytes,
    String expectedContentSha256,
  ) async {
    return VaultDto.fromJson(
      await vaultApiClient.uploadContent(id, bytes, expectedContentSha256),
    );
  }

  Future<void> deleteVault(String id) {
    return vaultApiClient.deleteVault(id);
  }

  Future<void> deleteAllVaults() {
    return vaultApiClient.deleteAllVaults();
  }
}
