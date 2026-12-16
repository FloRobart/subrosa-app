import 'dart:async';
import 'dart:typed_data';

import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';
import 'package:subrosa_app/utils/envelope_sha256.dart';

/// A vault stored by the fake server.
class StoredVault {
  StoredVault({
    required this.id,
    required this.name,
    required this.bytes,
    required this.version,
  });

  final String id;
  final String name;
  Uint8List bytes;
  int version;
  final DateTime createdAt = DateTime.now();
  DateTime updatedAt = DateTime.now();

  /// SHA-256 of the bytes, as subrosa-api computes it when it stores them.
  String get contentSha256 => envelopeSha256(bytes);

  RemoteVault toRemote() {
    return RemoteVault(
      id: id,
      name: name,
      sizeBytes: bytes.length,
      contentSha256: contentSha256,
      version: version,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// A copy that the changes of this vault leave untouched.
  StoredVault copy() {
    return StoredVault(
      id: id,
      name: name,
      bytes: Uint8List.fromList(bytes),
      version: version,
    );
  }
}

/// In-memory subrosa-api, shared by the devices of a test.
class FakeSyncServer {
  final Map<String, StoredVault> vaults = {};
  int _nextId = 1;

  /// Copies the vaults, like a backup of the database.
  Map<String, StoredVault> backUp() {
    return vaults.map((id, vault) => MapEntry(id, vault.copy()));
  }

  /// Puts the vaults of [backup] back, like a restoration of the database: what was
  /// sent since the backup is lost, and the versions go back to the ones it holds.
  void restore(Map<String, StoredVault> backup) {
    vaults
      ..clear()
      ..addAll(backup.map((id, vault) => MapEntry(id, vault.copy())));
  }

  /// When set, an upload waits for this completer before being applied: the test can
  /// act on the device while the upload is "on the network".
  Completer<void>? uploadGate;

  /// When set, a download waits for this completer before answering.
  Completer<void>? downloadGate;

  /// When set, every request is refused like a busy server would, with this delay.
  Duration? busyRetryAfter;

  /// When true, every request fails like a device without network.
  bool isOffline = false;

  /// When set, every request is refused like an expired or revoked token. The callback
  /// logs the device out first, like the interceptor of the real client does.
  Future<void> Function()? refuseToken;

  /// Requests of the version of a vault, and downloads of its bytes, since the start.
  int versionRequests = 0;
  int downloads = 0;

  String nextId() => 'vault-${_nextId++}';

  /// Refuses the requests while the device is offline or, like subrosa-api, while
  /// [busyRetryAfter] or [refuseToken] is set.
  Future<void> refuseIfAsked() async {
    if (isOffline) {
      throw const SyncOfflineException();
    }

    final retryAfter = busyRetryAfter;
    if (retryAfter != null) {
      throw SyncServerBusyException(retryAfter);
    }

    final logOut = refuseToken;
    if (logOut != null) {
      await logOut();
      throw const SyncNotLoggedInException();
    }
  }

  Future<void> waitForUploadGate() async {
    final gate = uploadGate;
    if (gate != null) {
      await gate.future;
    }
  }

  Future<void> waitForDownloadGate() async {
    final gate = downloadGate;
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

  /// The links set aside by uuid of local vault, like `SyncLinkArchiveLocal`.
  final Map<String, SyncMetadata> archivedLinks = {};

  @override
  Future<SyncMetadata> getMetadata() async => metadata;

  @override
  Future<void> saveMetadata(SyncMetadata newMetadata) async {
    metadata = newMetadata;
  }

  @override
  Future<void> saveMetadataKeepingLocalChanges(SyncMetadata newMetadata) async {
    metadata = newMetadata.copyWith(hasLocalChanges: metadata.hasLocalChanges);
  }

  @override
  Future<void> markLocalChanges() async {
    metadata = metadata.copyWith(hasLocalChanges: true);
  }

  @override
  Future<void> archiveLink(SyncMetadata link) async {
    final localVaultUuid = link.localVaultUuid;
    if (link.remoteVaultId == null || localVaultUuid == null) {
      return;
    }

    archivedLinks[localVaultUuid] = link;
  }

  @override
  Future<SyncMetadata?> takeArchivedLink(String localVaultUuid) async {
    return archivedLinks.remove(localVaultUuid);
  }

  @override
  Future<void> forgetArchivedLinksTo(String remoteVaultId) async {
    archivedLinks.removeWhere((_, link) => link.remoteVaultId == remoteVaultId);
  }

  @override
  Future<void> forgetArchivedLinks() async {
    archivedLinks.clear();
  }

  @override
  Future<List<RemoteVault>> listRemoteVaults() async {
    await server.refuseIfAsked();
    return server.vaults.values.map((vault) => vault.toRemote()).toList();
  }

  @override
  Future<RemoteVault> getRemoteVault(String id) async {
    await server.refuseIfAsked();
    server.versionRequests++;
    return _stored(id).toRemote();
  }

  /// Like the real repository, refuses a file larger than the application accepts.
  @override
  Future<Uint8List> downloadRemoteVault(String id) async {
    await server.refuseIfAsked();
    server.downloads++;
    await server.waitForDownloadGate();
    final bytes = _stored(id).bytes;
    if (bytes.length > Constantes.maxVaultSizeBytes) {
      throw const SyncRemoteFileTooLargeException(Constantes.maxVaultSizeBytes);
    }

    return bytes;
  }

  /// Like subrosa-api, refuses a name already used by another vault of the account.
  @override
  Future<RemoteVault> createRemoteVault(String name, Uint8List bytes) async {
    await server.refuseIfAsked();
    if (server.vaults.values.any((stored) => stored.name == name)) {
      throw const SyncNameTakenException();
    }

    final vault = StoredVault(
      id: server.nextId(),
      name: name,
      bytes: bytes,
      version: 1,
    );
    server.vaults[vault.id] = vault;

    return vault.toRemote();
  }

  /// Like subrosa-api, refuses the upload when the vault no longer holds the bytes whose
  /// SHA-256 is [expectedContentSha256], whatever its version.
  @override
  Future<RemoteVault> uploadRemoteVault(
    String id,
    Uint8List bytes,
    String expectedContentSha256,
  ) async {
    await server.waitForUploadGate();
    final vault = _stored(id);
    if (vault.contentSha256 != expectedContentSha256) {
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

  @override
  Future<void> deleteAllRemoteVaults() async {
    await server.refuseIfAsked();
    server.vaults.clear();
  }

  StoredVault _stored(String id) {
    final vault = server.vaults[id];
    if (vault == null) {
      throw const SyncRemoteVaultNotFoundException();
    }

    return vault;
  }
}
