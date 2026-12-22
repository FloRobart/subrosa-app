import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';
import 'package:subrosa_app/data/services/security/biometric_unlock_service.dart';
import 'package:subrosa_app/data/services/security/clipboard_service.dart';
import 'package:subrosa_app/data/services/vault/open_vault.dart';
import 'package:subrosa_app/data/services/vault/vault_file_writer.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/domain/models/vault/vault_security_settings.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/utils/vault_file_digest.dart';
import 'package:subrosa_app/utils/vault_file_name.dart';

/// Provides an instance of [VaultUseCase].
final vaultUseCaseProvider = Provider<VaultUseCase>((ref) {
  return VaultUseCase(
    kdbxService: ref.read(kdbxServiceProvider),
    fileRepository: ref.read(vaultFileRepositoryProvider),
    fileWriter: ref.read(vaultFileWriterProvider),
    syncRepository: ref.read(syncRepositoryProvider),
    biometricUnlock: ref.read(biometricUnlockServiceProvider),
    clipboardService: ref.read(clipboardServiceProvider),
    syncUseCase: ref.read(syncUseCaseProvider),
    session: ref.read(vaultSessionProvider.notifier),
  );
});

/// Lifecycle of the vault: creation, opening, locking, saving and master password.
///
/// The actions that weaken or destroy what protects the vault (export of a copy, change
/// of the key derivation, start and end of the biometric unlock, deletion of the file)
/// ask the master password again, so that a phone left unlocked for a minute neither
/// gives the file away nor loses it.
class VaultUseCase {
  VaultUseCase({
    required this.kdbxService,
    required this.fileRepository,
    required this.fileWriter,
    required this.syncRepository,
    required this.biometricUnlock,
    required this.clipboardService,
    required this.syncUseCase,
    required this.session,
  });

  final KdbxService kdbxService;
  final VaultFileRepository fileRepository;
  final VaultFileWriter fileWriter;
  final SyncRepository syncRepository;
  final BiometricUnlockService biometricUnlock;
  final ClipboardService clipboardService;
  final SyncUseCase syncUseCase;
  final VaultSessionManager session;

  /*========*/
  /* CREATE */
  /*========*/
  /// Creates a new vault in the private storage of the application and opens it.
  Future<void> createVault({
    required String masterPassword,
    VaultSecuritySettings security = const VaultSecuritySettings(),
  }) async {
    final file = await fileRepository.createPrivateFile(
      buildDefaultVaultFileName(DateTime.now()),
    );
    final credentials = KdbxService.buildCredentials(masterPassword);
    final kdbxFile = kdbxService.create(
      databaseName: Constantes.defaultDatabaseName,
      credentials: credentials,
      security: security,
    );
    final vault = OpenVault(
      kdbxFile: kdbxFile,
      credentials: credentials,
      file: file,
      fileDigest: null,
    );

    await fileWriter.write(vault);
    await fileRepository.setConfiguredFile(file);
    await _resetDeviceState();

    await session.setUnlocked(vault);
  }

  /// Lets the user choose an existing KeePass file. Returns false when cancelled.
  Future<bool> importExistingVault() async {
    final file = await fileRepository.pickExistingFile();
    if (file == null) {
      return false;
    }

    await _useFile(file);
    return true;
  }

  /// The vaults kept in the private storage of this device: a vault the user stopped
  /// using stays there, and can be opened again from the welcome screen.
  Future<List<VaultFileInfo>> listDeviceVaults() {
    return fileRepository.listPrivateFiles();
  }

  /// Uses again a vault kept in the private storage of this device.
  Future<void> reopenDeviceVault(VaultFileInfo file) {
    return _useFile(file);
  }

  /// Configures [file] for the next unlock. The biometric key and the link with the
  /// server belong to the previous file: they are reset.
  Future<void> _useFile(VaultFileInfo file) async {
    await fileRepository.setConfiguredFile(file);
    await _resetDeviceState();
    await session.setConfiguredFile(file);
  }

  /*========*/
  /* UNLOCK */
  /*========*/
  /// Opens the configured file with the master password.
  /// Throws [InvalidMasterPasswordException] or [VaultOpenException].
  Future<void> unlock(String masterPassword) {
    return _unlockWith(KdbxService.buildCredentials(masterPassword));
  }

  Future<bool> canUnlockWithBiometrics() => biometricUnlock.canUnlock();

  /// Opens the configured file with the key saved when the biometric unlock was enabled.
  /// Throws [BiometricCancelledException], or [BiometricKeyInvalidatedException] when the
  /// key is unusable: the biometric unlock is then disabled until the user enables it again.
  Future<void> unlockWithBiometrics() async {
    final keyHash = await biometricUnlock.readKey();

    try {
      await _unlockWith(Credentials.fromHash(keyHash));
    } on InvalidMasterPasswordException {
      /* The master password changed since the key was saved */
      await biometricUnlock.disable();
      throw const BiometricKeyInvalidatedException();
    }
  }

  Future<void> _unlockWith(Credentials credentials) async {
    final file = _configuredFile();
    final bytes = await fileRepository.readBytes(file);

    final KdbxFile kdbxFile;
    try {
      kdbxFile = await kdbxService.open(bytes, credentials);
    } on KdbxInvalidKeyException {
      throw const InvalidMasterPasswordException();
    } on Argon2UnavailableException {
      /* The browser cannot derive the key: the file itself is fine */
      rethrow;
    } on Object catch (error) {
      /* A damaged or unsupported file raises all kinds of errors, all shown the same way */
      throw VaultOpenException(error.toString());
    }

    final vault = OpenVault(
      kdbxFile: kdbxFile,
      credentials: credentials,
      file: file,
      fileDigest: vaultFileDigest(bytes),
    );
    await _recordChangesMadeOutsideApp(vault);
    await session.setUnlocked(vault);
  }

  /// Another KeePass application may have changed the file since SubRosa last wrote it:
  /// nothing else would tell the synchronisation that the server misses these changes.
  Future<void> _recordChangesMadeOutsideApp(OpenVault vault) async {
    final changedOutsideApp = await fileRepository.wasChangedOutsideApp(
      vault.file,
      currentDigest: vault.fileDigest!,
    );
    if (!changedOutsideApp) {
      return;
    }

    await syncUseCase.recordChangesMadeOutsideApp(vault);
  }

  VaultFileInfo _configuredFile() {
    final file = session.configuredFile;
    if (file == null) {
      throw StateError('No vault file is configured.');
    }

    return file;
  }

  /*=================*/
  /* BIOMETRIC SETUP */
  /*=================*/
  /// Saves the key of the open vault behind the biometrics of the device, after
  /// checking the master password: whoever holds the unlocked phone must not be able to
  /// add a way of opening the vault later, with a fingerprint of their own.
  /// Throws [InvalidMasterPasswordException], [BiometricUnavailableException] or
  /// [BiometricCancelledException].
  Future<void> enableBiometricUnlock({required String masterPassword}) async {
    verifyMasterPassword(masterPassword);
    await biometricUnlock.enable(session.openVault.credentials);
  }

  /// Ends the biometric unlock, after checking the master password: whoever holds the
  /// unlocked phone must not be able to lock its owner out of the quick unlock.
  Future<void> disableBiometricUnlock({required String masterPassword}) async {
    verifyMasterPassword(masterPassword);
    await biometricUnlock.disable();
  }

  /*======*/
  /* LOCK */
  /*======*/
  /// Forgets the decrypted content and any copied secret. The screens see the vault
  /// locked at once; its secrets are wiped as soon as the save in progress, if any,
  /// has written the file.
  Future<void> lock() async {
    final locking = session.lock();
    await clipboardService.clearSecret();
    await locking;
  }

  /// Forgets the configured file, to create or open another one. The file is kept: a
  /// vault of the private storage stays listed on the welcome screen, to be opened
  /// again, and its link with the server is set aside for that day.
  ///
  /// Only the biometric unlock ends with the file. Like [disableBiometricUnlock], this
  /// asks a proof that the owner is there: [masterPassword] while the vault is open,
  /// the biometric prompt itself while it is locked.
  /// Throws [InvalidMasterPasswordException] or [BiometricCancelledException].
  Future<void> forgetVault({String? masterPassword}) async {
    await _confirmEndOfBiometricUnlock(masterPassword);
    await _forgetConfiguredFile(deleteFile: false);
  }

  /// Deletes the file of the open vault from the device, after checking the master
  /// password, then forgets it.
  /// Throws [InvalidMasterPasswordException].
  Future<void> deleteVault({required String masterPassword}) async {
    verifyMasterPassword(masterPassword);
    await _forgetConfiguredFile(deleteFile: true);
  }

  /// True when forgetting the configured file ends a biometric unlock: the screens ask
  /// the master password of the open vault first.
  Future<bool> forgettingVaultEndsBiometricUnlock() =>
      biometricUnlock.isEnabled();

  Future<void> _confirmEndOfBiometricUnlock(String? masterPassword) async {
    if (!await biometricUnlock.isEnabled()) {
      return;
    }

    if (session.isUnlocked) {
      verifyMasterPassword(masterPassword ?? '');
      return;
    }

    try {
      await biometricUnlock.readKey();
    } on BiometricKeyInvalidatedException {
      /* The key was already unusable, and the biometric unlock ended with it */
    }
  }

  Future<void> _forgetConfiguredFile({required bool deleteFile}) async {
    await lock();
    await fileRepository.forgetConfiguredFile(deleteFile: deleteFile);
    await _resetDeviceState();
    await session.forgetFile();
  }

  /*======*/
  /* SAVE */
  /*======*/
  /// Applies [change] to the open vault and saves it, then schedules a synchronisation.
  /// Returns what [change] returned.
  ///
  /// When the file cannot be written, the change is taken back and the error thrown
  /// again: the user is told that it failed, and trying again must not apply it twice.
  /// [touchedObjects] are the accounts and folders that [change] modifies, moves or
  /// deletes, with the folders that receive or lose one of them.
  Future<T> saveChange<T>({
    required Iterable<KdbxObject> touchedObjects,
    required T Function() change,
  }) async {
    final undo = KdbxUndo.capture(session.openVault.kdbxFile, touchedObjects);

    final T result;
    try {
      result = change();
    } on Object {
      undo.changeApplied();
      undo.undo();
      rethrow;
    }

    undo.changeApplied();
    await _writeOrTakeBack(takeBack: undo.undo);
    await _announceWrittenChanges();

    return result;
  }

  /// Writes the changes made to the open vault. When the file cannot be written,
  /// [takeBack] undoes them and the error is thrown again.
  ///
  /// The revision of the session grows before the write: a synchronisation running at
  /// the same time knows that it may have missed this change.
  Future<void> _writeOrTakeBack({required void Function() takeBack}) async {
    session.markModified();
    try {
      await writeToDisk();
    } on Object {
      takeBack();
      session.markModified();
      rethrow;
    }
  }

  /// The file holds changes the server does not have: they are sent in a few seconds.
  Future<void> _announceWrittenChanges() async {
    await _markLocalChanges();
    syncUseCase.showLocalChanges();
    syncUseCase.scheduleSynchronisation();
  }

  /// Encrypts the open vault into its file, after merging what another writer saved
  /// in the file meanwhile (see [VaultFileWriter]). Returns the written bytes.
  Future<Uint8List> writeToDisk() {
    return fileWriter.write(session.openVault);
  }

  /// Lets the user save a copy of the file, after checking the master password.
  /// Returns false when cancelled.
  Future<bool> exportVault({required String masterPassword}) async {
    verifyMasterPassword(masterPassword);
    final vault = session.openVault;
    final bytes = await fileRepository.readBytes(vault.file);

    return fileRepository.exportBytes(vault.file.name, bytes);
  }

  /*=================*/
  /* MASTER PASSWORD */
  /*=================*/
  /// Replaces the master password after checking the current one. The backup of the
  /// previous version is removed: no copy openable with the old password stays behind.
  ///
  /// When the file cannot be written, the vault keeps the current password: the file
  /// still opens with it, and a later save must not write the new one behind the back
  /// of the user, who was told that the change failed.
  Future<void> changeMasterPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    verifyMasterPassword(currentPassword);
    final vault = session.openVault;
    final previousCredentials = vault.credentials;
    final previousChangeDate = vault.kdbxFile.body.meta.masterKeyChanged.get();
    final newCredentials = KdbxService.buildCredentials(newPassword);

    final masterKeyChanged = vault.kdbxFile.body.meta.masterKeyChanged;
    vault.replaceCredentials(newCredentials);
    masterKeyChanged.set(clock.now().toUtc());
    await _writeOrTakeBack(
      takeBack: () {
        vault.restoreCredentials(previousCredentials);
        masterKeyChanged.set(previousChangeDate);
      },
    );

    vault.wipeReplacedCredentials();
    await _announceWrittenChanges();
    await fileRepository.deleteBackup(vault.file);
    await biometricUnlock.replaceKey(newCredentials);
  }

  /// Throws [InvalidMasterPasswordException] when [password] does not open the vault:
  /// asked again before the actions that weaken or destroy what protects the vault.
  void verifyMasterPassword(String password) {
    final typedCredentials = KdbxService.buildCredentials(password);
    final matches = listEquals(
      typedCredentials.getHash(),
      session.openVault.credentials.getHash(),
    );
    typedCredentials.wipe();

    if (!matches) {
      throw const InvalidMasterPasswordException();
    }
  }

  /// Whether [password] opens the vault, null while no vault is open.
  bool? isMasterPassword(String password) {
    if (!session.isUnlocked) {
      return null;
    }

    try {
      verifyMasterPassword(password);
      return true;
    } on InvalidMasterPasswordException {
      return false;
    }
  }

  /*===================*/
  /* SECURITY SETTINGS */
  /*===================*/
  VaultSecuritySettings getSecuritySettings() {
    return kdbxService.readSecuritySettings(session.openVault.kdbxFile);
  }

  /// Applies new key derivation settings, after checking the master password. The
  /// backup of the previous version is removed: no copy with the weaker settings stays behind.
  /// When the file cannot be written, the vault keeps the previous settings.
  Future<void> updateSecuritySettings(
    VaultSecuritySettings security, {
    required String masterPassword,
  }) async {
    verifyMasterPassword(masterPassword);
    final vault = session.openVault;
    final previousSecurity = kdbxService.readSecuritySettings(vault.kdbxFile);

    kdbxService.applySecuritySettings(vault.kdbxFile, security);
    await _writeOrTakeBack(
      takeBack: () =>
          kdbxService.applySecuritySettings(vault.kdbxFile, previousSecurity),
    );

    await _announceWrittenChanges();
    await fileRepository.deleteBackup(vault.file);
  }

  bool get usesNativeArgon2 => kdbxService.usesNativeArgon2;

  /*===========*/
  /* UTILITIES */
  /*===========*/
  /// A new file means a new biometric key, and its own link with the server. A
  /// synchronisation of the previous file ends first: it must not link the new file
  /// with the remote copy of the previous one. The link of the previous file is set
  /// aside, so that opening it again keeps synchronising it with the same remote vault.
  Future<void> _resetDeviceState() async {
    await syncUseCase.stopSynchronisation();
    await biometricUnlock.disableIfEnabled();
    await syncUseCase.setAsideCurrentLink();
  }

  /// Only the flag is written: writing back the whole metadata read a moment earlier
  /// would undo a synchronisation that recorded a new version meanwhile.
  Future<void> _markLocalChanges() {
    return syncRepository.markLocalChanges();
  }
}
