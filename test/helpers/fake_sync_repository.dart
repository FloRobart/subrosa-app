import 'dart:async';
import 'dart:typed_data';

import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';

/// A vault stored by the fake server.
class StoredVault {
  StoredVault({required this.id, required this.name, required this.bytes, required this.version});

  final String id;
  final String name;
  Uint8List bytes;
  int version;
  final DateTime createdAt = DateTime.now();
  DateTime updatedAt = DateTime.now();

  RemoteVault toRemote() {
    return RemoteVault(
      id: id,
      name: name,
      sizeBytes: bytes.length,
      contentSha256: '',
      version: version,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

/// In-memory subrosa-api, shared by the devices of a test.
class FakeSyncServer {
  final Map<String, StoredVault> vaults = {};
  int _nextId = 1;

  /// When set, an upload waits for this completer before being applied: the test can
  /// act on the device while the upload is "on the network".
  Completer<void>? uploadGate;

  /// When set, every request is refused like a busy server would, with this delay.
  Duration? busyRetryAfter;

  String nextId() => 'vault-${_nextId++}';

  /// Like subrosa-api, refuses the requests while [busyRetryAfter] is set.
  void refuseIfBusy() {
    final retryAfter = busyRetryAfter;
    if (retryAfter != null) {
      throw SyncServerBusyException(retryAfter);
    }
  }

  Future<void> waitForUploadGate() async {
    final gate = uploadGate;
    if (gate != null) {
      await gate.future;
    }
  }
}

/// Synchronisation repository of one device: its own metadata, a shared server.
class FakeSyncRepository implements SyncRepository {
  FakeSyncRepository(this.server);

  final FakeSyncServer server;
  SyncMetadata metadata = const SyncMetadata();

  @override
  Future<SyncMetadata> getMetadata() async => metadata;

  @override
  Future<void> saveMetadata(SyncMetadata newMetadata) async {
    metadata = newMetadata;
  }

  @override
  Future<List<RemoteVault>> listRemoteVaults() async {
    return server.vaults.values.map((vault) => vault.toRemote()).toList();
  }

  @override
  Future<RemoteVault> getRemoteVault(String id) async {
    server.refuseIfBusy();
    return _stored(id).toRemote();
  }

  /// Like the real repository, refuses a file larger than the application accepts.
  @override
  Future<Uint8List> downloadRemoteVault(String id) async {
    final bytes = _stored(id).bytes;
    if (bytes.length > Constantes.maxVaultSizeBytes) {
      throw const SyncRemoteFileTooLargeException(Constantes.maxVaultSizeBytes);
    }

    return bytes;
  }

  /// Like subrosa-api, refuses a name already used by another vault of the account.
  @override
  Future<RemoteVault> createRemoteVault(String name, Uint8List bytes) async {
    server.refuseIfBusy();
    if (server.vaults.values.any((stored) => stored.name == name)) {
      throw const SyncNameTakenException();
    }

    final vault = StoredVault(id: server.nextId(), name: name, bytes: bytes, version: 1);
    server.vaults[vault.id] = vault;

    return vault.toRemote();
  }

  @override
  Future<RemoteVault> uploadRemoteVault(String id, Uint8List bytes, int expectedVersion) async {
    await server.waitForUploadGate();
    final vault = _stored(id);
    if (vault.version != expectedVersion) {
      throw SyncConflictException(vault.toRemote());
    }

    vault.bytes = bytes;
    vault.version++;
    vault.updatedAt = DateTime.now();

    return vault.toRemote();
  }

  @override
  Future<void> deleteRemoteVault(String id) async {
    server.vaults.remove(id);
  }

  StoredVault _stored(String id) {
    final vault = server.vaults[id];
    if (vault == null) {
      throw const SyncServerException(404, 'Vault not found');
    }

    return vault;
  }
}
