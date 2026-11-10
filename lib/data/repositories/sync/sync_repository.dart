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

  Future<List<RemoteVault>> listRemoteVaults();
  Future<RemoteVault> getRemoteVault(String id);
  Future<Uint8List> downloadRemoteVault(String id);
  Future<RemoteVault> createRemoteVault(String name, Uint8List bytes);

  /// Throws [SyncConflictException] when the server version is not [expectedVersion].
  Future<RemoteVault> uploadRemoteVault(
    String id,
    Uint8List bytes,
    int expectedVersion,
  );

  Future<void> deleteRemoteVault(String id);
}
