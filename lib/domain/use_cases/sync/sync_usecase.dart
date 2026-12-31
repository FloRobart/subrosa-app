import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kdbx/kdbx.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as path;
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';
import 'package:subrosa_app/data/services/security/biometric_unlock_service.dart';
import 'package:subrosa_app/data/services/security/vault_envelope_service.dart';
import 'package:subrosa_app/data/services/sync/remote_version_check_notifier.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/data/services/vault/open_vault.dart';
import 'package:subrosa_app/data/services/vault/vault_file_writer.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/sync/remote_version_check.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';
import 'package:subrosa_app/domain/models/sync/sync_state.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/utils/envelope_sha256.dart';
import 'package:subrosa_app/utils/vault_file_digest.dart';
import 'package:subrosa_app/utils/vault_file_name.dart';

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
    remoteVersionCheck: ref.read(remoteVersionCheckProvider.notifier),
    sendsUnlinkedVaultWithoutAsking: ref.read(appModeProvider) == AppMode.web,
  );
  ref.onDispose(useCase.cancelScheduledSynchronisation);

  return useCase;
});

/// What a synchronisation did. [downloaded]: the changes of the server were merged into
/// the local vault, which had nothing to send back; [merged]: the merged vault was also
/// sent back to the server.
enum SyncOutcome { skipped, upToDate, uploaded, downloaded, merged, created }

/// An envelope ready to be sent, with the salt of the key that sealed it and the SHA-256
/// of its bytes.
typedef _SealedVault = ({
  Uint8List envelope,
  String envelopeSalt,
  String contentSha256,
});

/// What the user answered for a synchronisation: the master password of the remote
/// file, the password the merged vault keeps, and whether a vault linked to none of the
/// server may be sent as a new one.
typedef _SyncRequest = ({
  String? remotePassword,
  bool? keepRemotePassword,
  bool createRemoteVault,
});

/// An envelope downloaded from the server, with the vault it belongs to and the SHA-256
/// of its bytes.
typedef _DownloadedEnvelope = ({
  String remoteVaultId,
  String contentSha256,
  Uint8List envelope,
});

/// A vault of the server downloaded to be used on this device, opened with the password
/// the user typed. [remote] carries the version the envelope was sealed as, and the
/// SHA-256 of the envelope.
typedef _AdoptedVault = ({
  RemoteVault remote,
  Uint8List bytes,
  KdbxFile kdbxFile,
  Credentials credentials,
  VaultEnvelopeKey envelopeKey,
});

/// What getting a vault of the server on this device did.
enum RemoteVaultAdoption {
  /// The vault was downloaded and became the file of the device.
  downloaded,

  /// The vault open on the device is the same one: it was linked to the vault of the
  /// server, and the synchronisation merges both.
  linkedToOpenVault,
}

/// The steps of getting a vault of the server on this device, in their order. Each one
/// can last a few seconds on a phone: the screen shows which one is running.
enum RemoteVaultAdoptionStep {
  /// The envelope of the vault is on its way from the server.
  downloading,

  /// The master password is turned into a key, which opens the envelope then the file.
  decrypting,

  /// The vault becomes the file of the device, or the open one is linked to it. Nothing
  /// changed on the device before this step.
  saving,
}

/// What the merge of the server file decided: the credentials that opened it, the salt
/// of the key that opened its envelope, the SHA-256 of that envelope, and the master
/// password the merged vault keeps.
typedef _RemoteMerge = ({
  Credentials remoteCredentials,
  String remoteEnvelopeSalt,
  String remoteEnvelopeSha256,
  bool adoptsRemotePassword,
  bool keepsLocalPassword,
});

/// Synchronisation of the vault with subrosa-api.
///
/// The server only stores an envelope encrypted on the device around the vault file
/// ([VaultEnvelopeService]): it cannot read the file, its header, nor its exact size.
/// When both the device and the server changed, the two files are merged account by
/// account, value by value: what changed on one side only is kept, and the last value
/// typed wins when both sides changed it, the other one staying in the history of the
/// account. A password saved on another device is never overwritten by an older file.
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
///
/// The device keeps up with the other devices without waiting for a change on its own
/// side: while the vault is locked, the server is asked whether a newer version exists,
/// downloaded at once ([checkRemoteVersion]) and merged right after the unlock. A vault
/// that only received the changes of the server is not sent back: each synchronisation
/// would otherwise make a new version, which the other devices would download and send
/// back in turn, and no device would ever find the server up to date.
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
    required this.remoteVersionCheck,
    this.sendsUnlinkedVaultWithoutAsking = false,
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
  final RemoteVersionCheckNotifier remoteVersionCheck;

  /// True in the web version: a vault linked to none of the server was created or
  /// chosen on the screen of the vaults of the account, to be kept there. It is
  /// sent at once, since the page keeps no copy of it.
  final bool sendsUnlinkedVaultWithoutAsking;

  /// Beyond this number of refusals in a row, the delay before a new try stops growing.
  static const int _maxBusyDelayDoublings = 10;

  Timer? _scheduledSync;
  Future<SyncOutcome>? _runningSync;

  /// Refusals of a busy server in a row, which make the delay before a new try grow.
  int _busyRefusals = 0;

  /// The check of the version of the server in progress, shared by its callers.
  Future<RemoteVersionCheck>? _runningCheck;

  /// Number of the latest check: an older check, or a check made before the device
  /// changed its file or its link with the server, neither shows its result nor keeps
  /// its download.
  int _lastCheckNumber = 0;

  /// The newer version found on the server while the vault was locked, merged by the
  /// next synchronisation.
  _DownloadedEnvelope? _envelopeDownloadedBeforeUnlock;

  /// The version the server gives to a vault it creates.
  static const int _firstRemoteVersion = 1;

  /*==========*/
  /* TRIGGERS */
  /*==========*/
  /// Synchronises a few seconds after the last change, so that a burst of edits
  /// results in a single exchange with the server.
  void scheduleSynchronisation() => _scheduleIn(Constantes.syncDebounce);

  /// Shows at once that a change waits to be sent, without waiting for the next
  /// synchronisation: the web version warns before its page closes on such a change.
  void showLocalChanges() {
    syncState.update(syncState.current.copyWith(hasLocalChanges: true));
  }

  void cancelScheduledSynchronisation() {
    _scheduledSync?.cancel();
    _scheduledSync = null;
  }

  /// Synchronises without a screen waiting for the result: after the unlock, at the
  /// return to the foreground, or a few seconds after a change. A remote file protected
  /// by another master password is reported through [syncStateProvider]: the banner at
  /// the top of the vault leads to the account screen, which asks for that password.
  Future<void> synchronizeInBackground() async {
    try {
      await synchronize();
    } on SyncRemotePasswordException {
      _logger.info(
        'The remote file has another master password, asked on the account screen',
      );
    }
  }

  /// Cancels the scheduled synchronisation and waits for the one running, if any: the
  /// device is about to use another file or to forget its link with the server, which a
  /// synchronisation of the previous file must not write back afterwards. What the last
  /// check of the server found, and a failure waiting for the user, belong to the
  /// previous file too.
  Future<void> stopSynchronisation() async {
    cancelScheduledSynchronisation();
    _discardPreviousCheck();
    _runningCheck = null;
    await _waitForRunningSynchronisation();
    await _showRememberedState();
  }

  Future<void> _waitForRunningSynchronisation() async {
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
      unawaited(synchronizeInBackground());
    });
  }

  /// True when the user enabled the synchronisation and is logged in.
  Future<bool> isEnabled() async {
    final settings = await settingsRepository.getAppSettings();
    return settings.syncEnabled && authManager.isAuthenticated;
  }

  /// Refreshes the state shown in the screens from what the device remembers. While the
  /// synchronisation is on, a failure waiting for the user stays shown, for example when
  /// the account screen opens: only a new synchronisation can tell that it is solved.
  Future<void> refreshState() async {
    final shown = syncState.current;
    if (shown.status.isFailure && await isEnabled()) {
      await _reportFailure(shown.status, shown.errorMessage);
      return;
    }

    await _showRememberedState();
  }

  /// Shows what the device remembers, without the failure of an earlier synchronisation:
  /// once a synchronisation got through, or once the device left the previous link.
  Future<void> _showRememberedState() async {
    final settings = await settingsRepository.getAppSettings();
    final metadata = await syncRepository.getMetadata();
    syncState.update(
      SyncState(
        status: _statusWithoutFailure(settings),
        remoteVaultId: metadata.remoteVaultId,
        lastVersion: metadata.lastVersion,
        lastSyncAt: metadata.lastSyncAt,
        hasLocalChanges: metadata.hasLocalChanges,
      ),
    );
  }

  /// Off, ready, or waiting for a new login once the session ended by itself. A logout
  /// asked by the user asks nothing, and neither does the startup while the saved token
  /// is still being read.
  SyncStatus _statusWithoutFailure(AppSettings settings) {
    if (!settings.syncEnabled) {
      return SyncStatus.disabled;
    }
    if (authManager.isAuthenticated) {
      return SyncStatus.idle;
    }
    if (settings.syncPausedByLogout || authManager.isReadingSavedToken) {
      return SyncStatus.disabled;
    }

    return SyncStatus.needsLogin;
  }

  /*=========================*/
  /* CHECK BEFORE THE UNLOCK */
  /*=========================*/
  /// Asks the server, while the vault is locked, whether another device sent a newer
  /// version since the last synchronisation of this device, and downloads it at once.
  /// The envelope stays sealed, since only the master password opens it: the
  /// synchronisation that follows the unlock merges it without downloading it again.
  ///
  /// The version and the SHA-256 of the bytes are compared rather than dates: a version
  /// only grows on the server, whatever the clocks of the devices say, and the SHA-256
  /// tells apart the bytes of two devices that a server restored from a backup gave the
  /// same version. When nothing changed, the only exchange is the request of the
  /// version, a few hundred bytes. The result is shown on the unlock screen through
  /// [remoteVersionCheckProvider].
  Future<RemoteVersionCheck> checkRemoteVersion() {
    final running = _runningCheck;
    if (running != null) {
      return running;
    }

    final checkNumber = _discardPreviousCheck();
    final check = _checkRemoteVersionGuarded(checkNumber).whenComplete(() {
      if (checkNumber == _lastCheckNumber) {
        _runningCheck = null;
      }
    });
    _runningCheck = check;

    return check;
  }

  /// Never throws: a server out of reach must not get in the way of the unlock.
  Future<RemoteVersionCheck> _checkRemoteVersionGuarded(int checkNumber) async {
    try {
      final metadata = await syncRepository.getMetadata();
      final remoteVaultId = metadata.remoteVaultId;
      final enabled = await isEnabled();
      if (!enabled || remoteVaultId == null) {
        return RemoteVersionCheck.notChecked;
      }

      _applyCheck(checkNumber, RemoteVersionCheck.checking);
      final answer = await _askNewerVersion(remoteVaultId, metadata);
      return _applyCheck(
        checkNumber,
        answer.check,
        downloaded: answer.downloaded,
      );
    } on Object catch (error) {
      _logger.info('The version of the server was not checked: $error');
      return _applyCheck(checkNumber, RemoteVersionCheck.failed);
    }
  }

  /// Asks the version of the server, and downloads the vault when the server holds other
  /// bytes than the ones this device synchronised last. An older version is left to the
  /// synchronisation, which refuses it and tells the user why.
  Future<({RemoteVersionCheck check, _DownloadedEnvelope? downloaded})>
  _askNewerVersion(String remoteVaultId, SyncMetadata metadata) async {
    final remote = await syncRepository.getRemoteVault(remoteVaultId);
    if (_serverIsUnchanged(remote, metadata)) {
      return (check: RemoteVersionCheck.upToDate, downloaded: null);
    }
    final lastVersion = metadata.lastVersion;
    if (lastVersion != null && remote.version < lastVersion) {
      return (check: RemoteVersionCheck.notChecked, downloaded: null);
    }

    final envelope = await syncRepository.downloadRemoteVault(remote.id);
    return (
      check: RemoteVersionCheck.newerVersionDownloaded,
      downloaded: (
        remoteVaultId: remote.id,
        contentSha256: envelopeSha256(envelope),
        envelope: envelope,
      ),
    );
  }

  /// Shows [check] on the unlock screen and keeps what it downloaded, unless a newer
  /// check, or a change of file or of link, made it outdated.
  RemoteVersionCheck _applyCheck(
    int checkNumber,
    RemoteVersionCheck check, {
    _DownloadedEnvelope? downloaded,
  }) {
    if (checkNumber != _lastCheckNumber) {
      return check;
    }

    remoteVersionCheck.update(check);
    _envelopeDownloadedBeforeUnlock = downloaded;
    return check;
  }

  /// Makes the previous check outdated: its result leaves the unlock screen and what it
  /// downloaded is dropped. Returns the number of the next check.
  int _discardPreviousCheck() {
    _lastCheckNumber++;
    _envelopeDownloadedBeforeUnlock = null;
    remoteVersionCheck.update(RemoteVersionCheck.notChecked);

    return _lastCheckNumber;
  }

  /// A check started before the unlock may still be downloading the newer version: the
  /// synchronisation waits for it rather than downloading the same version twice.
  Future<void> _waitForRunningCheck() async {
    final running = _runningCheck;
    if (running == null) {
      return;
    }

    await running;
  }

  /// The envelope of [remote]: the one downloaded before the unlock when it holds the
  /// same bytes, downloaded now otherwise. The bytes are compared rather than the
  /// versions: a server restored from a backup in between gives a version again, to
  /// other bytes. The envelope downloaded before the unlock serves once at most.
  Future<Uint8List> _envelopeOf(RemoteVault remote) async {
    final downloaded = _envelopeDownloadedBeforeUnlock;
    _envelopeDownloadedBeforeUnlock = null;
    if (downloaded != null &&
        downloaded.remoteVaultId == remote.id &&
        downloaded.contentSha256 == remote.contentSha256) {
      return downloaded.envelope;
    }

    return syncRepository.downloadRemoteVault(remote.id);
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
  /// - [SyncVaultChoiceRequiredException] is not thrown but reported: the account keeps
  ///   vaults on the server and this one is linked to none of them. [createRemoteVault]
  ///   sends it as a new one, once the user chose to.
  ///
  /// A synchronisation without answer of the user joins the one running, if any. One
  /// carrying an answer waits for it to end, then runs with that answer: joining the
  /// running one would drop the answer.
  Future<SyncOutcome> synchronize({
    String? remotePassword,
    bool? keepRemotePassword,
    bool createRemoteVault = false,
  }) async {
    final _SyncRequest request = (
      remotePassword: remotePassword,
      keepRemotePassword: keepRemotePassword,
      createRemoteVault: createRemoteVault,
    );

    var running = _runningSync;
    while (running != null) {
      if (!_carriesAnswer(request)) {
        return running;
      }

      await _waitForRunningSynchronisation();
      running = _runningSync;
    }

    final sync = _synchronizeGuarded(request).whenComplete(() {
      _runningSync = null;
    });
    _runningSync = sync;

    return sync;
  }

  static bool _carriesAnswer(_SyncRequest request) {
    return request.remotePassword != null ||
        request.keepRemotePassword != null ||
        request.createRemoteVault;
  }

  Future<SyncOutcome> _synchronizeGuarded(_SyncRequest request) async {
    final enabled = await isEnabled();
    if (!enabled || !session.isUnlocked) {
      await refreshState();
      return SyncOutcome.skipped;
    }

    await _waitForRunningCheck();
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
      final outcome = await _synchronizeWith(metadata, request);
      _busyRefusals = 0;
      await _showRememberedState();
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
    } on SyncVaultChoiceRequiredException {
      await _reportFailure(SyncStatus.needsVaultChoice, null);
      return SyncOutcome.skipped;
    } on Object catch (error) {
      /* Whatever goes wrong, the screens must not stay on "synchronising" */
      await _reportStoppedSynchronisation(error);
      return SyncOutcome.skipped;
    }
  }

  Future<SyncOutcome> _synchronizeWith(
    SyncMetadata metadata,
    _SyncRequest request,
  ) async {
    final vault = session.openVaultOrNull;
    if (vault == null) {
      throw const SyncCancelledException();
    }

    final link = await _linkOf(vault, metadata);
    final remoteVaultId = link?.remoteVaultId;
    if (link == null || remoteVaultId == null) {
      return _createRemoteVaultIfWanted(
        vault,
        createRemoteVault: request.createRemoteVault,
      );
    }

    _refuseUnlinkedLocalVault(vault, link);
    for (var attempt = 1; attempt <= Constantes.maxSyncAttempts; attempt++) {
      final remote = await syncRepository.getRemoteVault(remoteVaultId);
      await _resendVersionLostByServer(remote);
      final latestMetadata = await syncRepository.getMetadata();
      _refuseOlderVersion(remote, latestMetadata);

      try {
        if (_serverIsUnchanged(remote, latestMetadata)) {
          return await _uploadLocalChanges(vault, remote, latestMetadata);
        }

        return await _mergeRemoteChanges(
          vault,
          remote,
          latestMetadata,
          request.remotePassword,
          request.keepRemotePassword,
        );
      } on SyncConflictException {
        _logger.info('Synchronisation conflict, attempt $attempt');
      }
    }

    throw const SyncServerException(409, 'Trop de conflits de synchronisation');
  }

  /// The device remembers the root folder of the local vault linked to the remote one:
  /// another vault opened on this device must never be sent over it.
  void _refuseUnlinkedLocalVault(OpenVault vault, SyncMetadata metadata) {
    if (metadata.localVaultUuid == vault.rootGroup.uuid.uuid) {
      return;
    }

    throw const SyncUnrelatedVaultException();
  }

  /// The server did not change since the last synchronisation: it still holds the very
  /// bytes this device synchronised last, so the local changes can be sent as they are.
  /// The version alone is not enough: a server restored from a backup gives the same
  /// version again, to the bytes of another device, which a device comparing versions
  /// only would overwrite without ever merging them.
  bool _serverIsUnchanged(RemoteVault remote, SyncMetadata metadata) {
    return remote.version == metadata.lastVersion &&
        remote.contentSha256 == metadata.lastContentSha256;
  }

  /// The server holds other bytes under the version this device synchronised last: it
  /// was restored from a backup and lost that version, which the vault of this device
  /// still holds. It counts as a change not sent yet, so that the merge sends it back to
  /// the server instead of keeping it on this device only.
  Future<void> _resendVersionLostByServer(RemoteVault remote) async {
    final metadata = await syncRepository.getMetadata();
    final lastContentSha256 = metadata.lastContentSha256;
    final serverLostLastVersion =
        lastContentSha256 != null &&
        remote.version == metadata.lastVersion &&
        remote.contentSha256 != lastContentSha256;
    if (!serverLostLastVersion) {
      return;
    }

    _logger.warning(
      'The server lost the version synchronised last: it is sent back',
    );
    await syncRepository.markLocalChanges();
  }

  /// The version of a vault only grows on the server: an older one means a restored
  /// backup or a replayed file, which must not be merged into the local vault.
  void _refuseOlderVersion(RemoteVault remote, SyncMetadata metadata) {
    final lastVersion = metadata.lastVersion;
    if (lastVersion != null && remote.version < lastVersion) {
      throw SyncRollbackException(
        remoteVersion: remote.version,
        lastVersion: lastVersion,
      );
    }
  }

  /// The link of the open vault with the server: the one the device follows, or the one
  /// set aside when the user opened another file, found back by the root folder of the
  /// vault. Null when this vault was never linked on this device.
  Future<SyncMetadata?> _linkOf(OpenVault vault, SyncMetadata metadata) async {
    if (metadata.remoteVaultId != null) {
      return metadata;
    }

    final archivedLink = await syncRepository.takeArchivedLink(
      vault.rootGroup.uuid.uuid,
    );
    if (archivedLink == null) {
      return null;
    }

    /* A change saved since the vault was opened again stays pending, whatever the link
       remembered: the flag is only ever raised here */
    _logger.info(
      'The vault was linked before another file was opened: its link is restored',
    );
    await syncRepository.saveMetadataKeepingLocalChanges(archivedLink);
    if (archivedLink.hasLocalChanges) {
      await syncRepository.markLocalChanges();
    }

    return syncRepository.getMetadata();
  }

  /// The open vault is linked to no vault of the server. It is sent as a new one when the
  /// user asked for it, or when the account keeps no vault yet: its first synchronisation.
  /// When the account already keeps vaults, the user chooses between sending this one
  /// and using one of them here: sending it silently would split the vault of the user
  /// in two copies that no longer share their changes.
  Future<SyncOutcome> _createRemoteVaultIfWanted(
    OpenVault vault, {
    required bool createRemoteVault,
  }) async {
    if (createRemoteVault || sendsUnlinkedVaultWithoutAsking) {
      return _createRemoteVault(vault);
    }

    final remoteVaults = await syncRepository.listRemoteVaults();
    if (remoteVaults.isNotEmpty) {
      throw const SyncVaultChoiceRequiredException();
    }

    return _createRemoteVault(vault);
  }

  /// First synchronisation: the local file becomes the remote vault.
  Future<SyncOutcome> _createRemoteVault(OpenVault vault) async {
    final revisionBeforeUpload = session.revision;
    final sealed = await _sealForUpload(vault, asVersion: _firstRemoteVersion);
    final remote = await _createWithAvailableName(
      vault.file.name,
      sealed.envelope,
    );
    _refuseUnexpectedVersion(remote, expectedVersion: _firstRemoteVersion);
    await _saveSynchronised(vault, remote, revisionBeforeUpload, sealed);

    return SyncOutcome.created;
  }

  /// Creates the remote vault under the name of the file, or under a numbered name when
  /// the account already has a vault with this name: a vault unlinked from this device,
  /// or a creation whose answer was lost on the network.
  /// The name is made safe first: a file picked outside the application can hold
  /// characters that the server refuses.
  Future<RemoteVault> _createWithAvailableName(
    String fileName,
    Uint8List envelope,
  ) async {
    final safeFileName = sanitizeVaultFileName(fileName);

    for (
      var attempt = 1;
      attempt < Constantes.maxRemoteVaultNameAttempts;
      attempt++
    ) {
      try {
        return await syncRepository.createRemoteVault(
          _numberedName(safeFileName, attempt),
          envelope,
        );
      } on SyncNameTakenException {
        _logger.info(
          'The account already has a vault with this name, trying another one',
        );
      }
    }

    final lastName = _numberedName(
      safeFileName,
      Constantes.maxRemoteVaultNameAttempts,
    );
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
    final sealed = await _sealForUpload(vault, asVersion: remote.version + 1);
    final uploaded = await _uploadAsNextVersion(
      remote,
      sealed.envelope,
      expectedContentSha256: remote.contentSha256,
    );
    await _saveSynchronised(vault, uploaded, revisionBeforeUpload, sealed);

    return SyncOutcome.uploaded;
  }

  /// Sends [envelope] as the version following [remote], in place of the bytes whose
  /// SHA-256 is [expectedContentSha256]: the bytes this device knows, which the server
  /// must still hold, or it refuses the upload. The answer of the server is checked
  /// before the device remembers it: it must describe the same vault, at the version
  /// the envelope was sealed as.
  Future<RemoteVault> _uploadAsNextVersion(
    RemoteVault remote,
    Uint8List envelope, {
    required String expectedContentSha256,
  }) async {
    final uploaded = await syncRepository.uploadRemoteVault(
      remote.id,
      envelope,
      expectedContentSha256,
    );
    if (uploaded.id != remote.id) {
      throw const SyncServerException(
        null,
        'le serveur a répondu pour un autre coffre',
      );
    }

    _refuseUnexpectedVersion(uploaded, expectedVersion: remote.version + 1);
    return uploaded;
  }

  /// The server numbers the versions of a vault one by one, and the envelope just sent
  /// was sealed as [expectedVersion]: any other number in the answer would leave the
  /// device with a version that no envelope matches.
  void _refuseUnexpectedVersion(
    RemoteVault answer, {
    required int expectedVersion,
  }) {
    if (answer.version == expectedVersion) {
      return;
    }

    throw SyncServerException(
      null,
      'le serveur a enregistré la version ${answer.version} au lieu de la version $expectedVersion',
    );
  }

  /// The server changed: its file is merged into the local one. The merged vault goes
  /// back to the server only when it holds something the server does not have: a local
  /// change not sent yet, or the local password the user chose to keep.
  Future<SyncOutcome> _mergeRemoteChanges(
    OpenVault vault,
    RemoteVault remote,
    SyncMetadata metadata,
    String? remotePassword,
    bool? keepRemotePassword,
  ) async {
    final merge = await _mergeRemoteFile(
      vault,
      remote,
      remotePassword,
      keepRemotePassword,
    );
    session.markModified();

    final mustSendBack = metadata.hasLocalChanges || merge.keepsLocalPassword;
    final outcome = mustSendBack
        ? await _sendMergedVault(vault, remote, merge)
        : await _keepMergedVault(vault, remote, merge);

    if (merge.adoptsRemotePassword) {
      await biometricUnlock.replaceKey(merge.remoteCredentials);
    }

    return outcome;
  }

  /// Opens the envelope and the file of the server, with the credentials of the vault
  /// or with [remotePassword] when the user typed it, merges the file into the open
  /// vault, then applies the choice of the master password.
  Future<_RemoteMerge> _mergeRemoteFile(
    OpenVault vault,
    RemoteVault remote,
    String? remotePassword,
    bool? keepRemotePassword,
  ) async {
    final remoteEnvelope = await _envelopeOf(remote);
    final usesLocalCredentials = remotePassword == null;
    final remoteCredentials = usesLocalCredentials
        ? vault.credentials
        : KdbxService.buildCredentials(remotePassword);
    final (remoteBytes, remoteKey) = await _openEnvelope(
      vault,
      remoteEnvelope,
      remoteCredentials,
      remote,
    );
    final remoteEnvelopeSalt = remoteKey.saltBase64;

    final ({bool adoptsRemotePassword, DateTime? remoteKeyChangedAt})
    passwordChoice;
    try {
      passwordChoice = await _mergeRemoteBytes(
        vault,
        remoteBytes,
        remoteCredentials,
        remotePassword,
        keepRemotePassword,
      );
    } catch (_) {
      _forgetRemoteKey(vault, remoteKey);
      rethrow;
    }

    _applyPasswordChoice(
      vault,
      remoteCredentials: remoteCredentials,
      remoteKey: remoteKey,
      remoteKeyChangedAt: passwordChoice.remoteKeyChangedAt,
      usesLocalCredentials: usesLocalCredentials,
      adoptRemotePassword: passwordChoice.adoptsRemotePassword,
    );

    return (
      remoteCredentials: remoteCredentials,
      remoteEnvelopeSalt: remoteEnvelopeSalt,
      /* The bytes merged here: the server must still hold them for the merged vault to
         replace them, whatever version it announces */
      remoteEnvelopeSha256: envelopeSha256(remoteEnvelope),
      adoptsRemotePassword: passwordChoice.adoptsRemotePassword,
      keepsLocalPassword:
          !usesLocalCredentials && !passwordChoice.adoptsRemotePassword,
    );
  }

  /// Opens the file of the server and merges it into the open vault, which keeps the
  /// changes made on this device. Returns when the master password of the server file
  /// changed, and whether the merged vault adopts that password.
  Future<({bool adoptsRemotePassword, DateTime? remoteKeyChangedAt})>
  _mergeRemoteBytes(
    OpenVault vault,
    Uint8List remoteBytes,
    Credentials remoteCredentials,
    String? remotePassword,
    bool? keepRemotePassword,
  ) async {
    /* Read first: once the file is open, nothing may delay the merge */
    final metadata = await syncRepository.getMetadata();
    final remoteFile = await _openRemoteFile(
      vault,
      remoteBytes,
      remoteCredentials,
    );
    try {
      if (remoteFile.body.rootGroup.uuid != vault.rootGroup.uuid) {
        throw const SyncUnrelatedVaultException();
      }

      final remoteKeyChangedAt = remoteFile.body.meta.masterKeyChanged.get();
      final adoptsRemotePassword = _decidePassword(
        vault,
        remoteKeyChangedAt,
        remotePassword,
        keepRemotePassword,
      );
      kdbxService.merge(
        vault.kdbxFile,
        remoteFile,
        hasLocalChanges: metadata.hasLocalChanges,
      );

      return (
        adoptsRemotePassword: adoptsRemotePassword,
        remoteKeyChangedAt: remoteKeyChangedAt,
      );
    } finally {
      remoteFile.dispose();
    }
  }

  /// Sends the merged vault back to the server, as the version following [remote], in
  /// place of the bytes that were merged.
  Future<SyncOutcome> _sendMergedVault(
    OpenVault vault,
    RemoteVault remote,
    _RemoteMerge merge,
  ) async {
    final revisionBeforeUpload = session.revision;
    final sealed = await _sealForUpload(vault, asVersion: remote.version + 1);
    await _forgetOldPassword(vault, merge);

    final uploaded = await _uploadAsNextVersion(
      remote,
      sealed.envelope,
      expectedContentSha256: merge.remoteEnvelopeSha256,
    );
    await _saveSynchronised(vault, uploaded, revisionBeforeUpload, sealed);

    return SyncOutcome.merged;
  }

  /// Keeps the vault merged with [remote] on the device without sending it back: it
  /// holds nothing the server does not have. The local changes waiting to be sent are
  /// left as they are: a change saved meanwhile, by the user or by another writer of the
  /// file merged during the write, is not on the server, and another synchronisation
  /// sends it.
  Future<SyncOutcome> _keepMergedVault(
    OpenVault vault,
    RemoteVault remote,
    _RemoteMerge merge,
  ) async {
    final revisionBeforeWrite = session.revision;
    await _writeVault(vault);
    await _forgetOldPassword(vault, merge);

    await syncRepository.saveMetadataKeepingLocalChanges(
      _metadataOf(
        remote,
        contentSha256: merge.remoteEnvelopeSha256,
        envelopeSalt: merge.remoteEnvelopeSalt,
        localVaultUuid: vault.rootGroup.uuid.uuid,
      ),
    );
    if (session.revision != revisionBeforeWrite) {
      _logger.info('The vault changed during the merge, synchronising again');
      await syncRepository.markLocalChanges();
      scheduleSynchronisation();
    }

    return SyncOutcome.downloaded;
  }

  /// Once the file was written with the password of the server file, the old password
  /// opens nothing any more: its key material is wiped, and the backup of the previous
  /// version, which opens with it, is deleted.
  Future<void> _forgetOldPassword(OpenVault vault, _RemoteMerge merge) async {
    if (!merge.adoptsRemotePassword) {
      return;
    }

    vault.wipeReplacedCredentials();
    await fileRepository.deleteBackup(vault.file);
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
    final remoteIsNewer =
        remoteKeyChangedAt != null &&
        (localKeyChangedAt == null ||
            remoteKeyChangedAt.isAfter(localKeyChangedAt));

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
  /// is wiped from memory once the file was written with the new one.
  void _adoptCredentials(
    OpenVault vault,
    Credentials credentials,
    DateTime? keyChangedAt,
  ) {
    vault.replaceCredentials(credentials);
    if (keyChangedAt != null) {
      vault.kdbxFile.body.meta.masterKeyChanged.set(keyChangedAt);
    }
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
  /// Saves the open vault and seals the bytes in the envelope sent to the server, as the
  /// version [asVersion] of the remote vault: the number the server gives to this upload.
  Future<_SealedVault> _sealForUpload(
    OpenVault vault, {
    required int asVersion,
  }) async {
    final bytes = await _writeVault(vault);
    final key = await _sealingKeyOf(vault);
    final envelope = envelopeService.seal(bytes, key, vaultVersion: asVersion);

    return (
      envelope: envelope,
      envelopeSalt: key.saltBase64,
      contentSha256: envelopeSha256(envelope),
    );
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

  /// Opens the envelope downloaded for [remote] with [credentials]: the ones of the
  /// vault, or the ones built from the remote password asked to the user. Returns the
  /// vault file it holds and the key that opened it.
  ///
  /// The key is never given to the vault here: its salt comes from the server, and a
  /// salt imposed by a malicious server would let it attack every vault with a single
  /// dictionary. The caller adopts the key once the merge succeeded, and a key that did
  /// not open the envelope, or opened another version than the announced one, is wiped.
  Future<(Uint8List, VaultEnvelopeKey)> _openEnvelope(
    OpenVault vault,
    Uint8List envelope,
    Credentials credentials,
    RemoteVault remote,
  ) async {
    final salt = _saltOfRemoteEnvelope(envelope);

    _stopIfLocked(vault);
    final key = await _keyForSalt(vault, credentials, salt);
    try {
      _stopIfLocked(vault);
      final opened = envelopeService.open(envelope, key);
      _refuseOtherVersion(sealedVersion: opened.vaultVersion, remote: remote);

      return (opened.vaultBytes, key);
    } on VaultEnvelopeKeyException {
      _forgetRemoteKey(vault, key);
      throw const SyncRemotePasswordException();
    } on VaultEnvelopeFormatException catch (error) {
      _forgetRemoteKey(vault, key);
      throw _unreadableEnvelopeError(error);
    } on Object {
      _forgetRemoteKey(vault, key);
      rethrow;
    }
  }

  /// Reads the salt in the header of an envelope downloaded from the server.
  Uint8List _saltOfRemoteEnvelope(Uint8List envelope) {
    try {
      return envelopeService.saltOf(envelope);
    } on VaultEnvelopeFormatException catch (error) {
      throw _unreadableEnvelopeError(error);
    }
  }

  /// What the synchronisation reports for bytes of the server it cannot read as an envelope.
  static Exception _unreadableEnvelopeError(
    VaultEnvelopeFormatException error,
  ) {
    if (error is VaultEnvelopeVersionException) {
      return const SyncUnsupportedEnvelopeException();
    }

    return SyncServerException(null, 'Fichier distant illisible : $error');
  }

  /// The envelope was sealed as [sealedVersion] by the device that sent it, and only the
  /// master password can seal one: unlike the number announced by the server, this one
  /// cannot be forged. An older version than the announced one is a replayed envelope.
  /// A newer one means that another device sent a version between the two requests:
  /// the synchronisation starts again from what the server holds now.
  void _refuseOtherVersion({
    required int sealedVersion,
    required RemoteVault remote,
  }) {
    if (sealedVersion == remote.version) {
      return;
    }

    if (sealedVersion > remote.version) {
      throw SyncConflictException(remote);
    }

    throw SyncReplayedVersionException(
      sealedVersion: sealedVersion,
      announcedVersion: remote.version,
    );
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

  /// True when the account keeps vaults on the server while the vault of this device is
  /// linked to none of them: a first synchronisation would send it as one more vault,
  /// instead of joining the one the other devices of the user share.
  Future<bool> accountHasUnlinkedVaults() async {
    final metadata = await syncRepository.getMetadata();
    if (metadata.remoteVaultId != null) {
      return false;
    }

    final remoteVaults = await syncRepository.listRemoteVaults();
    return remoteVaults.isNotEmpty;
  }

  /// Gets a remote vault on this device (new device or lost file): the vault is
  /// downloaded and becomes the file of the device.
  ///
  /// When the vault open on this device is the same one (a copy of the file, or the
  /// vault already linked), nothing replaces it: it is linked to [remote], and the
  /// synchronisation that follows merges both. Replacing the file would leave the
  /// changes of this device behind, out of the synchronisation.
  ///
  /// [onStep] is told each step as it starts.
  /// Throws [InvalidMasterPasswordException] when [masterPassword] does not open it.
  Future<RemoteVaultAdoption> adoptRemoteVault(
    RemoteVault remote,
    String masterPassword, {
    void Function(RemoteVaultAdoptionStep step)? onStep,
  }) async {
    onStep?.call(RemoteVaultAdoptionStep.downloading);
    final envelope = await syncRepository.downloadRemoteVault(remote.id);

    onStep?.call(RemoteVaultAdoptionStep.decrypting);
    final adopted = await _openAdoptedVault(remote, envelope, masterPassword);

    onStep?.call(RemoteVaultAdoptionStep.saving);
    final openVault = session.openVaultOrNull;
    if (openVault != null &&
        openVault.rootGroup.uuid == adopted.kdbxFile.body.rootGroup.uuid) {
      adopted.kdbxFile.dispose();
      adopted.envelopeKey.wipe();
      await _linkOpenVaultTo(remote, openVault);

      return RemoteVaultAdoption.linkedToOpenVault;
    }

    await _replaceDeviceVault(adopted);
    return RemoteVaultAdoption.downloaded;
  }

  /// Opens the [envelope] downloaded for [remote] with the password typed by the user.
  Future<_AdoptedVault> _openAdoptedVault(
    RemoteVault remote,
    Uint8List envelope,
    String masterPassword,
  ) async {
    final credentials = KdbxService.buildCredentials(masterPassword);
    final (opened, envelopeKey) = await _openAdoptedEnvelope(
      envelope,
      credentials,
    );

    try {
      _refuseReplayedAdoption(
        sealedVersion: opened.vaultVersion,
        remote: remote,
      );
      final kdbxFile = await kdbxService.open(opened.vaultBytes, credentials);

      return (
        /* The version sealed in the envelope, and its bytes, are the ones the device now
           holds: the list the user chose the vault in may be a few minutes old */
        remote: remote.copyWith(
          version: opened.vaultVersion,
          contentSha256: envelopeSha256(envelope),
        ),
        bytes: opened.vaultBytes,
        kdbxFile: kdbxFile,
        credentials: credentials,
        envelopeKey: envelopeKey,
      );
    } on KdbxInvalidKeyException {
      envelopeKey.wipe();
      throw const InvalidMasterPasswordException();
    } on SyncReplayedVersionException {
      envelopeKey.wipe();
      rethrow;
    } on Argon2UnavailableException {
      /* The browser cannot derive the key of the file: the file itself is fine */
      envelopeKey.wipe();
      rethrow;
    } on Object catch (error) {
      envelopeKey.wipe();
      throw VaultOpenException(error.toString());
    }
  }

  /// A vault got from the list of the account may have changed since the list was
  /// loaded: a newer version than the listed one is expected. An older one is a
  /// replayed envelope.
  void _refuseReplayedAdoption({
    required int sealedVersion,
    required RemoteVault remote,
  }) {
    if (sealedVersion >= remote.version) {
      return;
    }

    throw SyncReplayedVersionException(
      sealedVersion: sealedVersion,
      announcedVersion: remote.version,
    );
  }

  /// The downloaded vault becomes the file of the device, and follows the server.
  Future<void> _replaceDeviceVault(_AdoptedVault adopted) async {
    /* A synchronisation of the previous file must not write its link after this one */
    await stopSynchronisation();
    await setAsideCurrentLink();

    /* The name chosen on the server is made safe and unique by the repository */
    final file = await fileRepository.createPrivateFile(adopted.remote.name);
    await fileRepository.writeBytes(file, adopted.bytes);
    await fileRepository.setConfiguredFile(file);
    await biometricUnlock.disableIfEnabled();

    /* The adopted vault follows the server from now on: a link set aside for it is outdated */
    final adoptedVaultUuid = adopted.kdbxFile.body.rootGroup.uuid.uuid;
    await syncRepository.takeArchivedLink(adoptedVaultUuid);
    await _saveSynchronisedMetadata(
      adopted.remote,
      hasLocalChanges: false,
      contentSha256: adopted.remote.contentSha256,
      envelopeSalt: adopted.envelopeKey.saltBase64,
      localVaultUuid: adoptedVaultUuid,
    );

    await session.setUnlocked(
      OpenVault(
        kdbxFile: adopted.kdbxFile,
        credentials: adopted.credentials,
        file: file,
        fileDigest: vaultFileDigest(adopted.bytes),
        envelopeKey: adopted.envelopeKey,
      ),
    );
    await refreshState();
  }

  /// The open vault and [remote] are the same vault: the device follows [remote] from
  /// now on. Nothing is merged here: the link remembers no version, so the next
  /// synchronisation merges the file of the server into the open vault, then sends back
  /// what the server does not have. A vault already linked to [remote] keeps its link.
  Future<void> _linkOpenVaultTo(RemoteVault remote, OpenVault openVault) async {
    final metadata = await syncRepository.getMetadata();
    if (metadata.remoteVaultId == remote.id) {
      return;
    }

    await stopSynchronisation();
    await syncRepository.saveMetadata(
      SyncMetadata(
        remoteVaultId: remote.id,
        hasLocalChanges: true,
        localVaultUuid: openVault.rootGroup.uuid.uuid,
      ),
    );
    await refreshState();
  }

  /// True when getting [remoteVaultId] on this device would leave changes behind: the
  /// vault of the device linked to it holds changes that were never sent, and cannot be
  /// merged while it is locked. Once unlocked, it synchronises and nothing is left.
  Future<bool> adoptionWouldAbandonChanges(String remoteVaultId) async {
    if (session.isUnlocked) {
      return false;
    }

    final metadata = await syncRepository.getMetadata();
    return metadata.remoteVaultId == remoteVaultId && metadata.hasLocalChanges;
  }

  /// Opens the envelope of a vault adopted from the server with the password typed by
  /// the user. Throws [InvalidMasterPasswordException] when it does not open it and
  /// [VaultOpenException] when the bytes are not an envelope.
  Future<(OpenedVaultEnvelope, VaultEnvelopeKey)> _openAdoptedEnvelope(
    Uint8List envelope,
    Credentials credentials,
  ) async {
    final salt = _saltOfRemoteEnvelope(envelope);
    final key = await envelopeService.deriveKey(credentials, salt: salt);
    try {
      return (envelopeService.open(envelope, key), key);
    } on VaultEnvelopeKeyException {
      key.wipe();
      throw const InvalidMasterPasswordException();
    } on VaultEnvelopeFormatException catch (error) {
      key.wipe();
      throw _unreadableEnvelopeError(error);
    }
  }

  /// Stops synchronising with the current remote vault, without deleting anything.
  Future<void> unlinkRemoteVault() async {
    await stopSynchronisation();
    await syncRepository.saveMetadata(
      const SyncMetadata(hasLocalChanges: true),
    );
    await refreshState();
  }

  /// Deletes a vault of the server, and forgets the links set aside to it. Returns true
  /// when it was the vault linked to the open one, which is then unlinked.
  Future<bool> deleteRemoteVault(String id) async {
    await syncRepository.deleteRemoteVault(id);
    await syncRepository.forgetArchivedLinksTo(id);

    final metadata = await syncRepository.getMetadata();
    if (metadata.remoteVaultId != id) {
      return false;
    }

    await unlinkRemoteVault();
    return true;
  }

  /// Deletes every vault of the account on the server for good: the user deletes the
  /// account. The synchronisation stops first, and every link of the device with the
  /// server is forgotten, the one of the open vault and the ones set aside.
  Future<void> deleteAllRemoteVaults() async {
    await stopSynchronisation();
    await syncRepository.deleteAllRemoteVaults();
    await syncRepository.saveMetadata(const SyncMetadata());
    await syncRepository.forgetArchivedLinks();
    await refreshState();
  }

  /// The device stops using the open file: its link with the server is set aside, so
  /// that opening this vault again finds it back instead of sending it as a new vault,
  /// and the next file starts without a link.
  Future<void> setAsideCurrentLink() async {
    final link = await syncRepository.getMetadata();
    await syncRepository.archiveLink(link);
    await syncRepository.saveMetadata(const SyncMetadata());
  }

  /// The file of [vault] was changed by another application since SubRosa last wrote it.
  /// The next synchronisation merges it with the vault of the server, then sends it.
  ///
  /// The SHA-256 synchronised last is forgotten to force the merge: the file may also
  /// have been replaced by an older copy, which must not be sent over the newer accounts
  /// of the server. A vault linked to none of the server has nothing to record.
  Future<void> recordChangesMadeOutsideApp(OpenVault vault) async {
    final metadata = await syncRepository.getMetadata();
    final link = await _linkOf(vault, metadata);
    if (link == null || link.localVaultUuid != vault.rootGroup.uuid.uuid) {
      return;
    }

    _logger.info('The vault file was changed by another application');
    await syncRepository.saveMetadataKeepingLocalChanges(
      link.copyWith(lastContentSha256: null),
    );
    await syncRepository.markLocalChanges();
  }

  /*===========*/
  /* UTILITIES */
  /*===========*/
  /// Records the version now on the server and links it with the local vault. A change
  /// saved while the upload was running is not on the server yet: it stays pending and
  /// another synchronisation is scheduled. The revision of the session never goes back,
  /// so a change saved just before the vault was locked is never taken for sent.
  /// The SHA-256 remembered is the one of the envelope [sent], computed on this device
  /// rather than read in the answer of the server: bytes the server would hold instead
  /// are merged before anything replaces them.
  Future<void> _saveSynchronised(
    OpenVault vault,
    RemoteVault remote,
    int revisionBeforeUpload,
    _SealedVault sent,
  ) async {
    final changedMeanwhile = session.revision != revisionBeforeUpload;
    await _saveSynchronisedMetadata(
      remote,
      hasLocalChanges: changedMeanwhile,
      contentSha256: sent.contentSha256,
      envelopeSalt: sent.envelopeSalt,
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
    required String contentSha256,
    required String envelopeSalt,
    required String localVaultUuid,
  }) {
    return syncRepository.saveMetadata(
      _metadataOf(
        remote,
        hasLocalChanges: hasLocalChanges,
        contentSha256: contentSha256,
        envelopeSalt: envelopeSalt,
        localVaultUuid: localVaultUuid,
      ),
    );
  }

  /// What the device remembers once its vault holds the version [remote] of the server,
  /// whose envelope has the SHA-256 [contentSha256].
  SyncMetadata _metadataOf(
    RemoteVault remote, {
    required String contentSha256,
    required String envelopeSalt,
    required String localVaultUuid,
    bool hasLocalChanges = false,
  }) {
    return SyncMetadata(
      remoteVaultId: remote.id,
      lastVersion: remote.version,
      lastContentSha256: contentSha256,
      lastSyncAt: DateTime.now(),
      hasLocalChanges: hasLocalChanges,
      envelopeSalt: envelopeSalt,
      localVaultUuid: localVaultUuid,
    );
  }

  /// The server refuses the requests for a while: the screens say so, and the
  /// synchronisation is tried again after the delay it asked for, or after a delay
  /// doubling at each refusal in a row.
  Future<void> _retryLater(Duration? retryAfter) async {
    final delay = retryAfter ?? _busyRetryDelay();
    _busyRefusals++;

    await _reportFailure(
      SyncStatus.serverBusy,
      'Le serveur est occupé : nouvel essai dans ${delay.inSeconds} s.',
    );
    _scheduleIn(delay);
  }

  Duration _busyRetryDelay() {
    final doublings = min(_busyRefusals, _maxBusyDelayDoublings);
    final delay = Constantes.syncBusyRetryDelay * (1 << doublings);

    return delay < Constantes.syncMaxBusyRetryDelay
        ? delay
        : Constantes.syncMaxBusyRetryDelay;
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
        /* The server refused the token and the account is logged out: unless the user
           asked for it, the vault asks to log in again */
        await _showRememberedState();
      default:
        await _reportFailure(SyncStatus.error, errorMessageOf(error));
    }
  }

  /// What the screens tell the user about a synchronisation stopped by [error].
  static String errorMessageOf(Object error) {
    return switch (error) {
      SyncUnrelatedVaultException() =>
        'Le fichier du serveur ne vient pas du même coffre que celui de cet appareil.',
      SyncRollbackException(:final remoteVersion, :final lastVersion) =>
        'Le serveur a renvoyé une version plus ancienne du coffre (version $remoteVersion, '
            'alors que la version $lastVersion avait déjà été synchronisée). Vérifiez le '
            'serveur, puis dissociez et réassociez le coffre.',
      SyncReplayedVersionException(
        :final sealedVersion,
        :final announcedVersion,
      ) =>
        'Le serveur a envoyé la version $sealedVersion du coffre en l\'annonçant comme la '
            'version $announcedVersion. Rien n\'a été modifié sur cet appareil : vérifiez le '
            'serveur avant de synchroniser de nouveau.',
      SyncUnsupportedEnvelopeException() =>
        'Le coffre du serveur a été envoyé par une autre version de SubRosa, dans un format '
            'que celle-ci ne lit pas. Mettez SubRosa à jour sur cet appareil. Si le coffre a '
            'été envoyé par une version plus ancienne, supprimez-le du serveur puis envoyez-le '
            'de nouveau.',
      SyncRemoteVaultNotFoundException() =>
        'Le coffre relié à cet appareil n\'existe plus sur le serveur : il a sans doute été '
            'supprimé depuis un autre appareil. Dissociez-le, puis envoyez-le de nouveau ou '
            'utilisez un autre coffre du serveur.',
      SyncRemoteFileTooLargeException() =>
        'Le fichier du serveur dépasse la taille acceptée.',
      SyncLocalFileTooLargeException() =>
        'Le coffre dépasse la taille acceptée par le serveur.',
      SyncAccountStorageFullException() =>
        'Votre compte a atteint l\'espace que le serveur garde pour un compte : supprimez un '
            'coffre du serveur depuis l\'écran du compte, ou allégez celui-ci (pièces '
            'jointes) pour le synchroniser.',
      SyncUploadTooSlowException() =>
        'La connexion est trop lente : le serveur a interrompu l\'envoi du coffre. Un '
            'nouvel essai aura lieu à la prochaine modification.',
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
