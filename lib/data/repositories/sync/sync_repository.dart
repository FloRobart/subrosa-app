import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository_impl.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository_local.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository_remote.dart';
import 'package:subrosa_app/data/services/api/vaults/vault_api_client.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';

/// Provides an instance of [SyncRepository].
final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  final remote = SyncRepositoryRemote(
    vaultApiClient: ref.read(vaultApiClientProvider),
  );

  return SyncRepositoryImpl(remote: remote, local: const SyncRepositoryLocal());
});

/// Repository interface for the synchronisation of the vault with subrosa-api.
/// The remote methods throw the exceptions of `sync_exceptions.dart`.
abstract class SyncRepository {
  Future<SyncMetadata> getMetadata();
  Future<void> saveMetadata(SyncMetadata metadata);

  /// Saves [metadata] except [SyncMetadata.hasLocalChanges], which keeps its value: a
  /// synchronisation that sent nothing must not take a change saved meanwhile for sent.
  Future<void> saveMetadataKeepingLocalChanges(SyncMetadata metadata);

  /// Records that the local vault holds a change not sent to the server yet, without
  /// writing back the rest of the metadata, which a synchronisation may be updating.
  Future<void> markLocalChanges();

  /// Sets [link] aside, the link of the vault the device stops using: opening that vault
  /// again finds it back (see `SyncLinkArchiveLocal`).
  Future<void> archiveLink(SyncMetadata link);

  /// Takes back the link set aside for the vault whose root folder is [localVaultUuid],
  /// null when there is none.
  Future<SyncMetadata?> takeArchivedLink(String localVaultUuid);

  /// Forgets the links set aside to [remoteVaultId], deleted from the server.
  Future<void> forgetArchivedLinksTo(String remoteVaultId);

  /// Forgets every link set aside.
  Future<void> forgetArchivedLinks();

  Future<List<RemoteVault>> listRemoteVaults();
  Future<RemoteVault> getRemoteVault(String id);
  Future<Uint8List> downloadRemoteVault(String id);
  Future<RemoteVault> createRemoteVault(String name, Uint8List bytes);

  /// Replaces the bytes of the vault [id], if the server still holds the bytes whose
  /// SHA-256 is [expectedContentSha256]. Throws [SyncConflictException] when it holds
  /// other bytes.
  Future<RemoteVault> uploadRemoteVault(
    String id,
    Uint8List bytes,
    String expectedContentSha256,
  );

  Future<void> deleteRemoteVault(String id);

  /// Deletes every vault of the account on the server for good.
  Future<void> deleteAllRemoteVaults();
}
