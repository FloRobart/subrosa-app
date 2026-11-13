import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kdbx/kdbx.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';
import 'package:subrosa_app/data/services/security/biometric_unlock_service.dart';
import 'package:subrosa_app/data/services/security/vault_envelope_service.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/data/services/vault/open_vault.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';
import 'package:subrosa_app/domain/models/sync/sync_state.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';

final _logger = Logger('SyncUseCase');

/// Provides the single [SyncUseCase] of the application.
final syncUseCaseProvider = Provider<SyncUseCase>((ref) {
  final useCase = SyncUseCase(
    kdbxService: ref.read(kdbxServiceProvider),
    envelopeService: ref.read(vaultEnvelopeServiceProvider),
    syncRepository: ref.read(syncRepositoryProvider),
    fileRepository: ref.read(vaultFileRepositoryProvider),
    settingsRepository: ref.read(settingsRepositoryProvider),
    authManager: ref.read(authNotifierProvider.notifier),
    biometricUnlock: ref.read(biometricUnlockServiceProvider),
    session: ref.read(vaultSessionProvider.notifier),
    syncState: ref.read(syncStateProvider.notifier),
  );
  ref.onDispose(useCase.cancelScheduledSynchronisation);

  return useCase;
});

/// What a synchronisation did.
enum SyncOutcome { skipped, upToDate, uploaded, merged, created }

/// Synchronisation of the vault with subrosa-api.
///
/// The server only stores an envelope encrypted on the device around the vault file
/// ([VaultEnvelopeService]): it cannot read the file, its header, nor its exact size.
/// When both the device and the server changed, the two files are merged account by
/// account: the most recently modified version of each account wins and the other one
/// goes to its history, so a password saved on another device is never overwritten by
/// an older file.
///
/// The bytes sent to the server always come from a fresh save of the open vault: the
/// save and the writes of the user are serialised by the kdbx file, so an upload never
/// sends a half written file, and a change saved during the upload is detected through
/// the revision of the session and sent at the next synchronisation.
class SyncUseCase {
  SyncUseCase({
    required this.kdbxService,
    required this.envelopeService,
    required this.syncRepository,
    required this.fileRepository,
    required this.settingsRepository,
    required this.authManager,
    required this.biometricUnlock,
    required this.session,
    required this.syncState,
  });

  final KdbxService kdbxService;
  final VaultEnvelopeService envelopeService;
  final SyncRepository syncRepository;
  final VaultFileRepository fileRepository;
  final SettingsRepository settingsRepository;
  final AuthManager authManager;
  final BiometricUnlockService biometricUnlock;
  final VaultSessionManager session;
  final SyncStateNotifier syncState;

  Timer? _scheduledSync;
  Future<SyncOutcome>? _runningSync;

  /*==========*/
  /* TRIGGERS */
  /*==========*/
  /// Synchronises a few seconds after the last change, so that a burst of edits
  /// results in a single exchange with the server.
  void scheduleSynchronisation() {
    _scheduledSync?.cancel();
    _scheduledSync = Timer(Constantes.syncDebounce, () {
      unawaited(synchronize());
    });
  }

  void cancelScheduledSynchronisation() {
    _scheduledSync?.cancel();
    _scheduledSync = null;
  }

  /// True when the user enabled the synchronisation and is logged in.
  Future<bool> isEnabled() async {
    final settings = await settingsRepository.getAppSettings();
    return settings.syncEnabled && authManager.isAuthenticated;
  }

  /// Refreshes the state shown in the screens from what the device remembers.
  Future<void> refreshState() async {
    final enabled = await isEnabled();
    final metadata = await syncRepository.getMetadata();
    syncState.update(
      SyncState(
        status: enabled ? SyncStatus.idle : SyncStatus.disabled,
        remoteVaultId: metadata.remoteVaultId,
        lastVersion: metadata.lastVersion,
        lastSyncAt: metadata.lastSyncAt,
        hasLocalChanges: metadata.hasLocalChanges,
      ),
    );
  }

  /*=============*/
  /* SYNCHRONIZE */
  /*=============*/
  /// Synchronises the open vault. Errors are reported through [syncStateProvider],
  /// except two which the caller handles with the user:
  /// - [SyncRemotePasswordException]: the remote file has another master password,
  ///   asked to the user and passed as [remotePassword];
  /// - [SyncPasswordChoiceException]: both passwords open a file, the user chooses which
  ///   one the merged vault keeps, passed as [keepRemotePassword].
  Future<SyncOutcome> synchronize({String? remotePassword, bool? keepRemotePassword}) {
    final running = _runningSync;
    if (running != null) {
      return running;
    }

    final sync = _synchronizeGuarded(remotePassword, keepRemotePassword).whenComplete(() {
      _runningSync = null;
    });
    _runningSync = sync;

    return sync;
  }

  Future<SyncOutcome> _synchronizeGuarded(
    String? remotePassword,
    bool? keepRemotePassword,
  ) async {
    final enabled = await isEnabled();
    if (!enabled || !session.isUnlocked) {
      await refreshState();
      return SyncOutcome.skipped;
    }

    final metadata = await syncRepository.getMetadata();
    syncState.update(
      SyncState(
        status: SyncStatus.syncing,
        remoteVaultId: metadata.remoteVaultId,
        lastVersion: metadata.lastVersion,
        lastSyncAt: metadata.lastSyncAt,
        hasLocalChanges: metadata.hasLocalChanges,
      ),
    );

    try {
      final outcome = await _synchronizeWith(metadata, remotePassword, keepRemotePassword);
      await refreshState();
      return outcome;
    } on SyncRemotePasswordException {
      await _reportFailure(SyncStatus.needsRemotePassword, null);
      rethrow;
    } on SyncPasswordChoiceException {
      await _reportFailure(SyncStatus.needsRemotePassword, null);
      rethrow;
    } on SyncOfflineException {
      await _reportFailure(SyncStatus.offline, null);
      return SyncOutcome.skipped;
    } on SyncNotLoggedInException {
      await _reportFailure(SyncStatus.disabled, 'Compte déconnecté.');
      return SyncOutcome.skipped;
    } on SyncUnrelatedVaultException {
      await _reportFailure(
        SyncStatus.error,
        'Le fichier du serveur ne vient pas du même coffre que celui de cet appareil.',
      );
      return SyncOutcome.skipped;
    } on SyncRollbackException catch (error) {
      await _reportFailure(
        SyncStatus.error,
        'Le serveur a renvoyé une version plus ancienne du coffre (version '
        '${error.remoteVersion}, alors que la version ${error.lastVersion} avait déjà été '
        'synchronisée). Vérifiez le serveur, puis dissociez et réassociez le coffre.',
      );
      return SyncOutcome.skipped;
    } on SyncRemoteFileTooLargeException {
      await _reportFailure(SyncStatus.error, 'Le fichier du serveur dépasse la taille acceptée.');
      return SyncOutcome.skipped;
    } on SyncServerException catch (error) {
      await _reportFailure(SyncStatus.error, 'Erreur du serveur : ${error.message}');
      return SyncOutcome.skipped;
    } on Object catch (error) {
      /* Whatever goes wrong, the screens must not stay on "synchronising" */
      await _reportFailure(SyncStatus.error, 'Synchronisation impossible : $error');
      return SyncOutcome.skipped;
    }
  }

  Future<SyncOutcome> _synchronizeWith(
    SyncMetadata metadata,
    String? remotePassword,
    bool? keepRemotePassword,
  ) async {
    final vault = session.openVault;
    final remoteVaultId = metadata.remoteVaultId;
    if (remoteVaultId == null) {
      return _createRemoteVault(vault);
    }

    for (var attempt = 1; attempt <= Constantes.maxSyncAttempts; attempt++) {
      final remote = await syncRepository.getRemoteVault(remoteVaultId);
      final latestMetadata = await syncRepository.getMetadata();
      _refuseOlderVersion(remote, latestMetadata);

      try {
        if (remote.version == latestMetadata.lastVersion) {
          return await _uploadLocalChanges(vault, remote, latestMetadata);
        }

        return await _mergeRemoteChanges(vault, remote, remotePassword, keepRemotePassword);
      } on SyncConflictException {
        _logger.info('Synchronisation conflict, attempt $attempt');
      }
    }

    throw const SyncServerException(409, 'Trop de conflits de synchronisation');
  }

  /// The version of a vault only grows on the server: an older one means a restored
  /// backup or a replayed file, which must not be merged into the local vault.
  void _refuseOlderVersion(RemoteVault remote, SyncMetadata metadata) {
    final lastVersion = metadata.lastVersion;
    if (lastVersion != null && remote.version < lastVersion) {
      throw SyncRollbackException(remoteVersion: remote.version, lastVersion: lastVersion);
    }
  }

  /// First synchronisation: the local file becomes the remote vault.
  Future<SyncOutcome> _createRemoteVault(OpenVault vault) async {
    final revisionBeforeUpload = session.revision;
    final envelope = await _sealForUpload(vault);
    final remote = await syncRepository.createRemoteVault(vault.file.name, envelope);
    await _saveSynchronised(vault, remote, revisionBeforeUpload);

    return SyncOutcome.created;
  }

  /// The server did not change since the last synchronisation: send the local changes, if any.
  Future<SyncOutcome> _uploadLocalChanges(
    OpenVault vault,
    RemoteVault remote,
    SyncMetadata metadata,
  ) async {
    if (!metadata.hasLocalChanges) {
      return SyncOutcome.upToDate;
    }

    final revisionBeforeUpload = session.revision;
    final envelope = await _sealForUpload(vault);
    final uploaded = await syncRepository.uploadRemoteVault(remote.id, envelope, remote.version);
    await _saveSynchronised(vault, uploaded, revisionBeforeUpload);

    return SyncOutcome.uploaded;
  }

  /// The server changed: merge its file into the local one, then send the result.
  Future<SyncOutcome> _mergeRemoteChanges(
    OpenVault vault,
    RemoteVault remote,
    String? remotePassword,
    bool? keepRemotePassword,
  ) async {
    final remoteEnvelope = await syncRepository.downloadRemoteVault(remote.id);
    final remoteCredentials = remotePassword == null
        ? vault.credentials
        : KdbxService.buildCredentials(remotePassword);
    final (remoteBytes, remoteKey) = await _openEnvelope(
      vault,
      remoteEnvelope,
      remoteCredentials,
      usesLocalCredentials: remotePassword == null,
    );

    final bool adoptRemotePassword;
    final DateTime? remoteKeyChangedAt;
    try {
      final remoteFile = await _openRemoteFile(remoteBytes, remoteCredentials);
      try {
        if (remoteFile.body.rootGroup.uuid != vault.rootGroup.uuid) {
          throw const SyncUnrelatedVaultException();
        }

        remoteKeyChangedAt = remoteFile.body.meta.masterKeyChanged.get();
        adoptRemotePassword = _decidePassword(vault, remoteKeyChangedAt, remotePassword, keepRemotePassword);
        kdbxService.merge(vault.kdbxFile, remoteFile);
      } finally {
        remoteFile.dispose();
      }
    } catch (_) {
      _forgetRemoteKey(vault, remoteKey);
      rethrow;
    }

    if (adoptRemotePassword) {
      _adoptCredentials(vault, remoteCredentials, remoteKeyChangedAt);
      _adoptEnvelopeKey(vault, remoteKey);
    } else if (remotePassword != null) {
      /* The local password wins: the other devices will be asked to adopt it */
      vault.kdbxFile.body.meta.masterKeyChanged.setToNow();
      _forgetRemoteKey(vault, remoteKey);
    }

    session.markModified();
    final revisionBeforeUpload = session.revision;
    final mergedEnvelope = await _sealForUpload(vault);
    if (adoptRemotePassword) {
      /* The backup of the previous version opens with the old password */
      await fileRepository.deleteBackup(vault.file);
    }

    final uploaded = await syncRepository.uploadRemoteVault(
      remote.id,
      mergedEnvelope,
      remote.version,
    );
    await _saveSynchronised(vault, uploaded, revisionBeforeUpload);

    if (adoptRemotePassword) {
      await biometricUnlock.replaceKey(remoteCredentials);
    }

    return SyncOutcome.merged;
  }

  /// With two different master passwords, the user chooses which one the merged vault
  /// keeps. Throws [SyncPasswordChoiceException] until the choice is made; the password
  /// changed most recently is proposed by default.
  bool _decidePassword(
    OpenVault vault,
    DateTime? remoteKeyChangedAt,
    String? remotePassword,
    bool? keepRemotePassword,
  ) {
    if (remotePassword == null) {
      return false;
    }

    final localKeyChangedAt = vault.kdbxFile.body.meta.masterKeyChanged.get();
    final remoteIsNewer = remoteKeyChangedAt != null &&
        (localKeyChangedAt == null || remoteKeyChangedAt.isAfter(localKeyChangedAt));

    if (keepRemotePassword == null) {
      throw SyncPasswordChoiceException(
        remoteKeyIsNewer: remoteIsNewer,
        remoteKeyChangedAt: remoteKeyChangedAt,
        localKeyChangedAt: localKeyChangedAt,
      );
    }

    return keepRemotePassword;
  }

  /// The vault now opens with the password of the remote file. The previous key material
  /// is wiped from memory.
  void _adoptCredentials(OpenVault vault, Credentials credentials, DateTime? keyChangedAt) {
    final previousCredentials = vault.credentials;
    vault.kdbxFile.credentials = credentials;
    vault.credentials = credentials;
    if (keyChangedAt != null) {
      vault.kdbxFile.body.meta.masterKeyChanged.set(keyChangedAt);
    }
    previousCredentials.wipe();
  }

  Future<KdbxFile> _openRemoteFile(Uint8List remoteBytes, Credentials credentials) async {
    try {
      return await kdbxService.open(remoteBytes, credentials);
    } on KdbxInvalidKeyException {
      throw const SyncRemotePasswordException();
    } on Object catch (error) {
      /* A damaged or crafted file raises all kinds of errors, none of them a reason to keep syncing */
      throw SyncServerException(null, 'Fichier distant illisible : $error');
    }
  }

  /// Encrypts the open vault into its file and returns the bytes: what is sent to the
  /// server is exactly what is on the disk.
  Future<Uint8List> _writeVault(OpenVault vault) {
    return kdbxService.saveTo(
      vault.kdbxFile,
      (bytes) => fileRepository.writeBytes(vault.file, bytes),
    );
  }

  /*==========*/
  /* ENVELOPE */
  /*==========*/
  /// Saves the open vault and seals the bytes in the envelope sent to the server.
  Future<Uint8List> _sealForUpload(OpenVault vault) async {
    final bytes = await _writeVault(vault);
    final key = await _envelopeKeyOf(vault);

    return envelopeService.seal(bytes, key);
  }

  /// The key of the envelope of the open vault. Derived at the first use of the session,
  /// and again when the master password changed or when [salt] is another salt than the
  /// one of the cached key (an envelope sealed by a device that did not know it).
  /// The salt comes from the cached key, else from the metadata of the device, else it
  /// is drawn at random.
  Future<VaultEnvelopeKey> _envelopeKeyOf(OpenVault vault, {Uint8List? salt}) async {
    final cached = vault.envelopeKey;
    final cachedIsCurrent = cached != null &&
        cached.matches(vault.credentials) &&
        (salt == null || cached.hasSalt(salt));
    if (cachedIsCurrent) {
      return cached;
    }

    final metadata = await syncRepository.getMetadata();
    final keySalt = salt ?? cached?.salt ?? metadata.envelopeSaltBytes;
    final key = await envelopeService.deriveKey(vault.credentials, salt: keySalt);

    cached?.wipe();
    vault.envelopeKey = key;

    return key;
  }

  /// Opens a downloaded envelope with the credentials of the device, or with the ones
  /// built from the remote password asked to the user. Returns the vault file it holds
  /// and the key that opened it (the cached key of the vault with the local credentials,
  /// a key of its own otherwise, to adopt or to forget).
  Future<(Uint8List, VaultEnvelopeKey)> _openEnvelope(
    OpenVault vault,
    Uint8List envelope,
    Credentials credentials, {
    required bool usesLocalCredentials,
  }) async {
    final Uint8List salt;
    try {
      salt = envelopeService.saltOf(envelope);
    } on VaultEnvelopeFormatException catch (error) {
      throw SyncServerException(null, 'Fichier distant illisible : $error');
    }

    final key = usesLocalCredentials
        ? await _envelopeKeyOf(vault, salt: salt)
        : await envelopeService.deriveKey(credentials, salt: salt);

    try {
      return (envelopeService.open(envelope, key), key);
    } on VaultEnvelopeKeyException {
      _forgetRemoteKey(vault, key);
      throw const SyncRemotePasswordException();
    } on VaultEnvelopeFormatException catch (error) {
      _forgetRemoteKey(vault, key);
      throw SyncServerException(null, 'Fichier distant illisible : $error');
    }
  }

  /// The vault now seals with the key of the remote envelope: its credentials are the
  /// ones of the vault from now on.
  void _adoptEnvelopeKey(OpenVault vault, VaultEnvelopeKey remoteKey) {
    if (identical(vault.envelopeKey, remoteKey)) {
      return;
    }

    vault.envelopeKey?.wipe();
    vault.envelopeKey = remoteKey;
  }

  /// Wipes a key derived from the remote password, unless it is the key of the vault.
  void _forgetRemoteKey(OpenVault vault, VaultEnvelopeKey remoteKey) {
    if (identical(vault.envelopeKey, remoteKey)) {
      return;
    }

    remoteKey.wipe();
  }

  /*==============*/
  /* REMOTE VAULTS */
  /*==============*/
  Future<List<RemoteVault>> listRemoteVaults() {
    return syncRepository.listRemoteVaults();
  }

  /// Downloads a remote vault to use it on this device (new device or lost file).
  /// Throws [InvalidMasterPasswordException] when [masterPassword] does not open it.
  Future<void> adoptRemoteVault(RemoteVault remote, String masterPassword) async {
    final envelope = await syncRepository.downloadRemoteVault(remote.id);
    final credentials = KdbxService.buildCredentials(masterPassword);
    final (bytes, envelopeKey) = await _openAdoptedEnvelope(envelope, credentials);

    final KdbxFile kdbxFile;
    try {
      kdbxFile = await kdbxService.open(bytes, credentials);
    } on KdbxInvalidKeyException {
      envelopeKey.wipe();
      throw const InvalidMasterPasswordException();
    } on Object catch (error) {
      envelopeKey.wipe();
      throw VaultOpenException(error.toString());
    }

    /* The name chosen on the server is made safe and unique by the repository */
    final file = await fileRepository.createPrivateFile(remote.name);
    await fileRepository.writeBytes(file, bytes);
    await fileRepository.setConfiguredFile(file);
    await _saveSynchronisedMetadata(
      remote,
      hasLocalChanges: false,
      envelopeSalt: envelopeKey.saltBase64,
    );

    session.setUnlocked(
      OpenVault(kdbxFile: kdbxFile, credentials: credentials, file: file, envelopeKey: envelopeKey),
    );
    await refreshState();
  }

  /// Opens the envelope of a vault adopted from the server with the password typed by
  /// the user. Throws [InvalidMasterPasswordException] when it does not open it and
  /// [VaultOpenException] when the bytes are not an envelope.
  Future<(Uint8List, VaultEnvelopeKey)> _openAdoptedEnvelope(
    Uint8List envelope,
    Credentials credentials,
  ) async {
    final Uint8List salt;
    try {
      salt = envelopeService.saltOf(envelope);
    } on VaultEnvelopeFormatException catch (error) {
      throw VaultOpenException(error.toString());
    }

    final key = await envelopeService.deriveKey(credentials, salt: salt);
    try {
      return (envelopeService.open(envelope, key), key);
    } on VaultEnvelopeKeyException {
      key.wipe();
      throw const InvalidMasterPasswordException();
    } on VaultEnvelopeFormatException catch (error) {
      key.wipe();
      throw VaultOpenException(error.toString());
    }
  }

  /// Stops synchronising with the current remote vault, without deleting anything.
  Future<void> unlinkRemoteVault() async {
    await syncRepository.saveMetadata(const SyncMetadata(hasLocalChanges: true));
    await refreshState();
  }

  Future<void> deleteRemoteVault(String id) async {
    await syncRepository.deleteRemoteVault(id);
    final metadata = await syncRepository.getMetadata();
    if (metadata.remoteVaultId == id) {
      await unlinkRemoteVault();
    }
  }

  /*===========*/
  /* UTILITIES */
  /*===========*/
  /// Records the version now on the server. A change saved while the upload was running
  /// is not on the server yet: it stays pending and another synchronisation is scheduled.
  Future<void> _saveSynchronised(OpenVault vault, RemoteVault remote, int revisionBeforeUpload) async {
    final changedMeanwhile = session.isUnlocked && session.revision != revisionBeforeUpload;
    await _saveSynchronisedMetadata(
      remote,
      hasLocalChanges: changedMeanwhile,
      envelopeSalt: vault.envelopeKey?.saltBase64,
    );

    if (changedMeanwhile) {
      _logger.info('The vault changed during the upload, synchronising again');
      scheduleSynchronisation();
    }
  }

  Future<void> _saveSynchronisedMetadata(
    RemoteVault remote, {
    required bool hasLocalChanges,
    required String? envelopeSalt,
  }) {
    return syncRepository.saveMetadata(
      SyncMetadata(
        remoteVaultId: remote.id,
        lastVersion: remote.version,
        lastSyncAt: DateTime.now(),
        hasLocalChanges: hasLocalChanges,
        envelopeSalt: envelopeSalt,
      ),
    );
  }

  Future<void> _reportFailure(SyncStatus status, String? message) async {
    final metadata = await syncRepository.getMetadata();
    syncState.update(
      SyncState(
        status: status,
        remoteVaultId: metadata.remoteVaultId,
        lastVersion: metadata.lastVersion,
        lastSyncAt: metadata.lastSyncAt,
        hasLocalChanges: metadata.hasLocalChanges,
        errorMessage: message,
      ),
    );
  }
}
