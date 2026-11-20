import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kdbx/kdbx.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as path;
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
import 'package:subrosa_app/data/services/vault/vault_file_writer.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';
import 'package:subrosa_app/domain/models/sync/sync_state.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/utils/vault_file_digest.dart';

final _logger = Logger('SyncUseCase');

/// Provides the single [SyncUseCase] of the application.
final syncUseCaseProvider = Provider<SyncUseCase>((ref) {
  final useCase = SyncUseCase(
    kdbxService: ref.read(kdbxServiceProvider),
    envelopeService: ref.read(vaultEnvelopeServiceProvider),
    syncRepository: ref.read(syncRepositoryProvider),
    fileRepository: ref.read(vaultFileRepositoryProvider),
    fileWriter: ref.read(vaultFileWriterProvider),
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

/// An envelope ready to be sent, with the salt of the key that sealed it.
typedef _SealedVault = ({Uint8List envelope, String envelopeSalt});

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
///
/// The server is not trusted with anything but storing the envelope: a salt read in a
/// downloaded envelope only becomes the salt of the vault once the envelope opened with
/// it, and the device remembers which local vault is linked to the remote one, so that
/// another vault opened on the device is never sent over it.
class SyncUseCase {
  SyncUseCase({
    required this.kdbxService,
    required this.envelopeService,
    required this.syncRepository,
    required this.fileRepository,
    required this.fileWriter,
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
  final VaultFileWriter fileWriter;
  final SettingsRepository settingsRepository;
  final AuthManager authManager;
  final BiometricUnlockService biometricUnlock;
  final VaultSessionManager session;
  final SyncStateNotifier syncState;

  /// Beyond this number of refusals in a row, the delay before a new try stops growing.
  static const int _maxBusyDelayDoublings = 10;

  Timer? _scheduledSync;
  Future<SyncOutcome>? _runningSync;

  /// Refusals of a busy server in a row, which make the delay before a new try grow.
  int _busyRefusals = 0;

  /*==========*/
  /* TRIGGERS */
  /*==========*/
  /// Synchronises a few seconds after the last change, so that a burst of edits
  /// results in a single exchange with the server.
  void scheduleSynchronisation() => _scheduleIn(Constantes.syncDebounce);

  void cancelScheduledSynchronisation() {
    _scheduledSync?.cancel();
    _scheduledSync = null;
  }

  /// Cancels the scheduled synchronisation and waits for the one running, if any: the
  /// device is about to use another file or to forget its link with the server, which a
  /// synchronisation of the previous file must not write back afterwards.
  Future<void> stopSynchronisation() async {
    cancelScheduledSynchronisation();
    final running = _runningSync;
    if (running == null) {
      return;
    }

    try {
      await running;
    } on Object catch (error) {
      /* The synchronisation already reported its failure to the screens */
      _logger.fine('The stopped synchronisation ended with: $error');
    }
  }

  void _scheduleIn(Duration delay) {
    _scheduledSync?.cancel();
    _scheduledSync = Timer(delay, () {
      unawaited(synchronize());
    });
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
      _busyRefusals = 0;
      await refreshState();
      return outcome;
    } on SyncRemotePasswordException {
      await _reportFailure(SyncStatus.needsRemotePassword, null);
      rethrow;
    } on SyncPasswordChoiceException {
      await _reportFailure(SyncStatus.needsRemotePassword, null);
      rethrow;
    } on SyncServerBusyException catch (error) {
      await _retryLater(error.retryAfter);
      return SyncOutcome.skipped;
    } on Object catch (error) {
      /* Whatever goes wrong, the screens must not stay on "synchronising" */
      await _reportStoppedSynchronisation(error);
      return SyncOutcome.skipped;
    }
  }

  Future<SyncOutcome> _synchronizeWith(
    SyncMetadata metadata,
    String? remotePassword,
    bool? keepRemotePassword,
  ) async {
    final vault = session.openVaultOrNull;
    if (vault == null) {
      throw const SyncCancelledException();
    }

    final remoteVaultId = metadata.remoteVaultId;
    if (remoteVaultId == null) {
      return _createRemoteVault(vault);
    }

    _refuseUnlinkedLocalVault(vault, metadata);
    for (var attempt = 1; attempt <= Constantes.maxSyncAttempts; attempt++) {
      final remote = await syncRepository.getRemoteVault(remoteVaultId);
      final latestMetadata = await syncRepository.getMetadata();
      _refuseOlderVersion(remote, latestMetadata);

      try {
        if (_canUploadWithoutMerge(remote, latestMetadata)) {
          return await _uploadLocalChanges(vault, remote, latestMetadata);
        }

        return await _mergeRemoteChanges(vault, remote, remotePassword, keepRemotePassword);
      } on SyncConflictException {
        _logger.info('Synchronisation conflict, attempt $attempt');
      }
    }

    throw const SyncServerException(409, 'Trop de conflits de synchronisation');
  }

  /// The device remembers the root folder of the local vault linked to the remote one:
  /// another vault opened on this device must never be sent over it.
  void _refuseUnlinkedLocalVault(OpenVault vault, SyncMetadata metadata) {
    final linkedVaultUuid = metadata.localVaultUuid;
    if (linkedVaultUuid == null || linkedVaultUuid == vault.rootGroup.uuid.uuid) {
      return;
    }

    throw const SyncUnrelatedVaultException();
  }

  /// The server did not change since the last synchronisation, and the link between the
  /// local and the remote vault was checked: the local changes are sent as they are. A
  /// link made by an earlier version of the application goes through a merge once,
  /// which compares the root folders of both files.
  bool _canUploadWithoutMerge(RemoteVault remote, SyncMetadata metadata) {
    return remote.version == metadata.lastVersion && metadata.localVaultUuid != null;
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
    final sealed = await _sealForUpload(vault);
    final remote = await _createWithAvailableName(vault.file.name, sealed.envelope);
    await _saveSynchronised(vault, remote, revisionBeforeUpload, sealed.envelopeSalt);

    return SyncOutcome.created;
  }

  /// Creates the remote vault under the name of the file, or under a numbered name when
  /// the account already has a vault with this name: a vault unlinked from this device,
  /// or a creation whose answer was lost on the network.
  Future<RemoteVault> _createWithAvailableName(String fileName, Uint8List envelope) async {
    for (var attempt = 1; attempt < Constantes.maxRemoteVaultNameAttempts; attempt++) {
      try {
        return await syncRepository.createRemoteVault(_numberedName(fileName, attempt), envelope);
      } on SyncNameTakenException {
        _logger.info('The account already has a vault with this name, trying another one');
      }
    }

    final lastName = _numberedName(fileName, Constantes.maxRemoteVaultNameAttempts);
    return syncRepository.createRemoteVault(lastName, envelope);
  }

  /// `vault.kdbx` for the first attempt, then `vault (2).kdbx`, `vault (3).kdbx`...
  static String _numberedName(String fileName, int attempt) {
    if (attempt == 1) {
      return fileName;
    }

    final baseName = path.basenameWithoutExtension(fileName);
    return '$baseName ($attempt)${path.extension(fileName)}';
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
    final sealed = await _sealForUpload(vault);
    final uploaded = await syncRepository.uploadRemoteVault(remote.id, sealed.envelope, remote.version);
    await _saveSynchronised(vault, uploaded, revisionBeforeUpload, sealed.envelopeSalt);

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
    final usesLocalCredentials = remotePassword == null;
    final remoteCredentials = usesLocalCredentials
        ? vault.credentials
        : KdbxService.buildCredentials(remotePassword);
    final (remoteBytes, remoteKey) = await _openEnvelope(vault, remoteEnvelope, remoteCredentials);

    final bool adoptRemotePassword;
    final DateTime? remoteKeyChangedAt;
    try {
      final remoteFile = await _openRemoteFile(vault, remoteBytes, remoteCredentials);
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

    _applyPasswordChoice(
      vault,
      remoteCredentials: remoteCredentials,
      remoteKey: remoteKey,
      remoteKeyChangedAt: remoteKeyChangedAt,
      usesLocalCredentials: usesLocalCredentials,
      adoptRemotePassword: adoptRemotePassword,
    );

    session.markModified();
    final revisionBeforeUpload = session.revision;
    final sealed = await _sealForUpload(vault);
    if (adoptRemotePassword) {
      /* The backup of the previous version opens with the old password */
      await fileRepository.deleteBackup(vault.file);
    }

    final uploaded = await syncRepository.uploadRemoteVault(remote.id, sealed.envelope, remote.version);
    await _saveSynchronised(vault, uploaded, revisionBeforeUpload, sealed.envelopeSalt);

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

  /// Applies the outcome of a merge to the credentials and to the key of the envelope.
  /// The remote key opened the remote envelope: when it belongs to the credentials the
  /// vault keeps (its own ones, or the remote password the user adopted), the vault seals
  /// with it from now on. When the user kept the local password, the remote key is
  /// wiped, and the change of master key is dated now so that the other devices adopt it.
  void _applyPasswordChoice(
    OpenVault vault, {
    required Credentials remoteCredentials,
    required VaultEnvelopeKey remoteKey,
    required DateTime? remoteKeyChangedAt,
    required bool usesLocalCredentials,
    required bool adoptRemotePassword,
  }) {
    if (adoptRemotePassword) {
      _adoptCredentials(vault, remoteCredentials, remoteKeyChangedAt);
    }
    if (usesLocalCredentials || adoptRemotePassword) {
      _adoptEnvelopeKey(vault, remoteKey);
      return;
    }

    vault.kdbxFile.body.meta.masterKeyChanged.setToNow();
    _forgetRemoteKey(vault, remoteKey);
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

  /// Opens the remote file. A vault locked meanwhile stops the synchronisation: the
  /// remote file is wiped instead of being merged.
  Future<KdbxFile> _openRemoteFile(
    OpenVault vault,
    Uint8List remoteBytes,
    Credentials credentials,
  ) async {
    final KdbxFile remoteFile;
    try {
      remoteFile = await kdbxService.open(remoteBytes, credentials);
    } on KdbxInvalidKeyException {
      throw const SyncRemotePasswordException();
    } on Object catch (error) {
      /* A damaged or crafted file raises all kinds of errors, none of them a reason to keep syncing */
      throw SyncServerException(null, 'Fichier distant illisible : $error');
    }

    if (vault.isDisposed) {
      remoteFile.wipeSecrets();
      throw const SyncCancelledException();
    }

    return remoteFile;
  }

  /// Encrypts the open vault into its file and returns the bytes: what is sent to the
  /// server is exactly what is on the disk. A vault locked before or during the save
  /// stops the synchronisation.
  Future<Uint8List> _writeVault(OpenVault vault) async {
    _stopIfLocked(vault);
    try {
      return await fileWriter.write(vault);
    } on StateError {
      /* A save started after the lock is refused by the wiped kdbx file */
      _stopIfLocked(vault);
      rethrow;
    }
  }

  /// Throws [SyncCancelledException] once the vault was locked.
  void _stopIfLocked(OpenVault vault) {
    if (vault.isDisposed) {
      throw const SyncCancelledException();
    }
  }

  /*==========*/
  /* ENVELOPE */
  /*==========*/
  /// Saves the open vault and seals the bytes in the envelope sent to the server.
  Future<_SealedVault> _sealForUpload(OpenVault vault) async {
    final bytes = await _writeVault(vault);
    final key = await _sealingKeyOf(vault);

    return (envelope: envelopeService.seal(bytes, key), envelopeSalt: key.saltBase64);
  }

  /// The key sealing the envelopes of the open vault. Derived at the first use of the
  /// session, and again when the master password changed, with the salt of the previous
  /// key, else the one remembered by the device, else a random one.
  Future<VaultEnvelopeKey> _sealingKeyOf(OpenVault vault) async {
    _stopIfLocked(vault);
    final cached = vault.envelopeKey;
    if (cached != null && cached.matches(vault.credentials)) {
      return cached;
    }

    final metadata = await syncRepository.getMetadata();
    _stopIfLocked(vault);
    final key = await envelopeService.deriveKey(
      vault.credentials,
      salt: cached?.salt ?? metadata.envelopeSaltBytes,
    );
    if (vault.isDisposed) {
      key.wipe();
      throw const SyncCancelledException();
    }

    _adoptEnvelopeKey(vault, key);
    return key;
  }

  /// Opens a downloaded envelope with [credentials]: the ones of the vault, or the ones
  /// built from the remote password asked to the user. Returns the vault file it holds
  /// and the key that opened it.
  ///
  /// The key is never given to the vault here: its salt comes from the server, and a
  /// salt imposed by a malicious server would let it attack every vault with a single
  /// dictionary. The caller adopts the key once the merge succeeded, and a key that did
  /// not open the envelope is wiped.
  Future<(Uint8List, VaultEnvelopeKey)> _openEnvelope(
    OpenVault vault,
    Uint8List envelope,
    Credentials credentials,
  ) async {
    final Uint8List salt;
    try {
      salt = envelopeService.saltOf(envelope);
    } on VaultEnvelopeFormatException catch (error) {
      throw SyncServerException(null, 'Fichier distant illisible : $error');
    }

    _stopIfLocked(vault);
    final key = await _keyForSalt(vault, credentials, salt);
    try {
      _stopIfLocked(vault);
      return (envelopeService.open(envelope, key), key);
    } on VaultEnvelopeKeyException {
      _forgetRemoteKey(vault, key);
      throw const SyncRemotePasswordException();
    } on VaultEnvelopeFormatException catch (error) {
      _forgetRemoteKey(vault, key);
      throw SyncServerException(null, 'Fichier distant illisible : $error');
    } on SyncCancelledException {
      _forgetRemoteKey(vault, key);
      rethrow;
    }
  }

  /// The key of [credentials] for [salt]: the key of the vault when it matches both,
  /// a newly derived one otherwise.
  Future<VaultEnvelopeKey> _keyForSalt(
    OpenVault vault,
    Credentials credentials,
    Uint8List salt,
  ) async {
    final cached = vault.envelopeKey;
    if (cached != null && cached.matches(credentials) && cached.hasSalt(salt)) {
      return cached;
    }

    return envelopeService.deriveKey(credentials, salt: salt);
  }

  /// The vault now seals with [key], whose salt is the one of its envelopes from now on.
  void _adoptEnvelopeKey(OpenVault vault, VaultEnvelopeKey key) {
    if (identical(vault.envelopeKey, key)) {
      return;
    }

    vault.envelopeKey?.wipe();
    vault.envelopeKey = key;
  }

  /// Wipes a key that the vault does not keep, unless it is the key of the vault.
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

    /* A synchronisation of the previous file must not write its link after this one */
    await stopSynchronisation();

    /* The name chosen on the server is made safe and unique by the repository */
    final file = await fileRepository.createPrivateFile(remote.name);
    await fileRepository.writeBytes(file, bytes);
    await fileRepository.setConfiguredFile(file);
    await biometricUnlock.disableIfEnabled();
    await _saveSynchronisedMetadata(
      remote,
      hasLocalChanges: false,
      envelopeSalt: envelopeKey.saltBase64,
      localVaultUuid: kdbxFile.body.rootGroup.uuid.uuid,
    );

    await session.setUnlocked(
      OpenVault(
        kdbxFile: kdbxFile,
        credentials: credentials,
        file: file,
        fileDigest: vaultFileDigest(bytes),
        envelopeKey: envelopeKey,
      ),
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
    await stopSynchronisation();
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
  /// Records the version now on the server and links it with the local vault. A change
  /// saved while the upload was running is not on the server yet: it stays pending and
  /// another synchronisation is scheduled. The revision of the session never goes back,
  /// so a change saved just before the vault was locked is never taken for sent.
  Future<void> _saveSynchronised(
    OpenVault vault,
    RemoteVault remote,
    int revisionBeforeUpload,
    String envelopeSalt,
  ) async {
    final changedMeanwhile = session.revision != revisionBeforeUpload;
    await _saveSynchronisedMetadata(
      remote,
      hasLocalChanges: changedMeanwhile,
      envelopeSalt: envelopeSalt,
      localVaultUuid: vault.rootGroup.uuid.uuid,
    );

    if (changedMeanwhile) {
      _logger.info('The vault changed during the upload, synchronising again');
      scheduleSynchronisation();
    }
  }

  Future<void> _saveSynchronisedMetadata(
    RemoteVault remote, {
    required bool hasLocalChanges,
    required String envelopeSalt,
    required String localVaultUuid,
  }) {
    return syncRepository.saveMetadata(
      SyncMetadata(
        remoteVaultId: remote.id,
        lastVersion: remote.version,
        lastSyncAt: DateTime.now(),
        hasLocalChanges: hasLocalChanges,
        envelopeSalt: envelopeSalt,
        localVaultUuid: localVaultUuid,
      ),
    );
  }

  /// The server refuses the requests for a while: the screens say so, and the
  /// synchronisation is tried again after the delay it asked for, or after a delay
  /// doubling at each refusal in a row.
  Future<void> _retryLater(Duration? retryAfter) async {
    final delay = retryAfter ?? _busyRetryDelay();
    _busyRefusals++;

    await _reportFailure(
      SyncStatus.error,
      'Le serveur est occupé : nouvel essai dans ${delay.inSeconds} s.',
    );
    _scheduleIn(delay);
  }

  Duration _busyRetryDelay() {
    final doublings = min(_busyRefusals, _maxBusyDelayDoublings);
    final delay = Constantes.syncBusyRetryDelay * (1 << doublings);

    return delay < Constantes.syncMaxBusyRetryDelay ? delay : Constantes.syncMaxBusyRetryDelay;
  }

  /// Reports a synchronisation stopped by [error]. The changes not sent yet stay
  /// pending: the next synchronisation sends them.
  Future<void> _reportStoppedSynchronisation(Object error) async {
    switch (error) {
      case SyncCancelledException():
        /* The vault was locked: nothing went wrong */
        await refreshState();
      case SyncOfflineException():
        await _reportFailure(SyncStatus.offline, null);
      case SyncNotLoggedInException():
        await _reportFailure(SyncStatus.disabled, 'Compte déconnecté.');
      default:
        await _reportFailure(SyncStatus.error, _errorMessageOf(error));
    }
  }

  String _errorMessageOf(Object error) {
    return switch (error) {
      SyncUnrelatedVaultException() =>
        'Le fichier du serveur ne vient pas du même coffre que celui de cet appareil.',
      SyncRollbackException(:final remoteVersion, :final lastVersion) =>
        'Le serveur a renvoyé une version plus ancienne du coffre (version $remoteVersion, '
            'alors que la version $lastVersion avait déjà été synchronisée). Vérifiez le '
            'serveur, puis dissociez et réassociez le coffre.',
      SyncRemoteFileTooLargeException() => 'Le fichier du serveur dépasse la taille acceptée.',
      SyncLocalFileTooLargeException() => 'Le coffre dépasse la taille acceptée par le serveur.',
      SyncVaultLimitException() =>
        'Votre compte a atteint le nombre maximal de coffres du serveur : supprimez-en un '
            'depuis l\'écran du compte pour synchroniser celui-ci.',
      SyncNameTakenException() =>
        'Votre compte a déjà plusieurs coffres portant le nom de ce fichier.',
      VaultFileReplacedException() =>
        'Le fichier du coffre a été remplacé sur cet appareil : verrouillez puis rouvrez le coffre.',
      SyncServerException(:final message) => 'Erreur du serveur : $message',
      _ => 'Synchronisation impossible : $error',
    };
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
