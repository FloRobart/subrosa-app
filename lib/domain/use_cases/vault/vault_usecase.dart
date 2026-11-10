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
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/domain/models/vault/vault_security_settings.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/utils/vault_file_name.dart';

/// Provides an instance of [VaultUseCase].
final vaultUseCaseProvider = Provider<VaultUseCase>((ref) {
  return VaultUseCase(
    kdbxService: ref.read(kdbxServiceProvider),
    fileRepository: ref.read(vaultFileRepositoryProvider),
    syncRepository: ref.read(syncRepositoryProvider),
    biometricUnlock: ref.read(biometricUnlockServiceProvider),
    clipboardService: ref.read(clipboardServiceProvider),
    syncUseCase: ref.read(syncUseCaseProvider),
    session: ref.read(vaultSessionProvider.notifier),
  );
});

/// Lifecycle of the vault: creation, opening, locking, saving and master password.
///
/// The actions that weaken the protection of the vault (export of a copy, change of
/// the key derivation, end of the biometric unlock) ask the master password again,
/// so that a phone left unlocked for a minute does not give the file away.
class VaultUseCase {
  VaultUseCase({
    required this.kdbxService,
    required this.fileRepository,
    required this.syncRepository,
    required this.biometricUnlock,
    required this.clipboardService,
    required this.syncUseCase,
    required this.session,
  });

  final KdbxService kdbxService;
  final VaultFileRepository fileRepository;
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

    await kdbxService.saveTo(kdbxFile, (bytes) => fileRepository.writeBytes(file, bytes));
    await fileRepository.setConfiguredFile(file);
    await _resetDeviceState();

    session.setUnlocked(
      OpenVault(kdbxFile: kdbxFile, credentials: credentials, file: file),
    );
  }

  /// Lets the user choose an existing KeePass file. Returns false when cancelled.
  Future<bool> importExistingVault() async {
    final file = await fileRepository.pickExistingFile();
    if (file == null) {
      return false;
    }

    await fileRepository.setConfiguredFile(file);
    await _resetDeviceState();
    session.setConfiguredFile(file);

    return true;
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
    } on Object catch (error) {
      /* A damaged or unsupported file raises all kinds of errors, all shown the same way */
      throw VaultOpenException(error.toString());
    }

    session.setUnlocked(
      OpenVault(kdbxFile: kdbxFile, credentials: credentials, file: file),
    );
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
  /// Saves the key of the open vault behind the biometrics of the device.
  /// Throws [BiometricUnavailableException] or [BiometricCancelledException].
  Future<void> enableBiometricUnlock() {
    return biometricUnlock.enable(session.openVault.credentials);
  }

  /// Ends the biometric unlock, after checking the master password: whoever holds the
  /// unlocked phone must not be able to lock its owner out of the quick unlock.
  Future<void> disableBiometricUnlock({required String masterPassword}) async {
    _verifyMasterPassword(masterPassword);
    await biometricUnlock.disable();
  }

  /*======*/
  /* LOCK */
  /*======*/
  /// Forgets the decrypted content and any copied secret.
  Future<void> lock() async {
    await clipboardService.clearSecret();
    session.lock();
  }

  /// Forgets the configured file, to create or import another one.
  Future<void> forgetVault({required bool deleteFile}) async {
    await lock();
    await fileRepository.forgetConfiguredFile(deleteFile: deleteFile);
    await _resetDeviceState();
    session.forgetFile();
  }

  /*======*/
  /* SAVE */
  /*======*/
  /// Saves the open vault, then schedules a synchronisation. The revision of the
  /// session grows before the write: a synchronisation running at the same time
  /// knows that it may have missed this change.
  Future<void> save() async {
    session.markModified();
    await writeToDisk();
    await _markLocalChanges();
    syncUseCase.scheduleSynchronisation();
  }

  /// Encrypts the open vault into its file. Returns the written bytes.
  Future<Uint8List> writeToDisk() {
    final vault = session.openVault;

    return kdbxService.saveTo(
      vault.kdbxFile,
      (bytes) => fileRepository.writeBytes(vault.file, bytes),
    );
  }

  /// Lets the user save a copy of the file, after checking the master password.
  /// Returns false when cancelled.
  Future<bool> exportVault({required String masterPassword}) async {
    _verifyMasterPassword(masterPassword);
    final vault = session.openVault;
    final bytes = await fileRepository.readBytes(vault.file);

    return fileRepository.exportBytes(vault.file.name, bytes);
  }

  /*=================*/
  /* MASTER PASSWORD */
  /*=================*/
  /// Replaces the master password after checking the current one. The backup of the
  /// previous version is removed: no copy openable with the old password stays behind.
  Future<void> changeMasterPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _verifyMasterPassword(currentPassword);
    final vault = session.openVault;
    final previousCredentials = vault.credentials;

    final newCredentials = KdbxService.buildCredentials(newPassword);
    vault.kdbxFile.credentials = newCredentials;
    vault.kdbxFile.body.meta.masterKeyChanged.setToNow();
    vault.credentials = newCredentials;
    await _saveWithoutBackup();
    previousCredentials.wipe();
    await biometricUnlock.replaceKey(newCredentials);
  }

  /// Throws [InvalidMasterPasswordException] when [password] does not open the vault.
  void _verifyMasterPassword(String password) {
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

  /*===================*/
  /* SECURITY SETTINGS */
  /*===================*/
  VaultSecuritySettings getSecuritySettings() {
    return kdbxService.readSecuritySettings(session.openVault.kdbxFile);
  }

  /// Applies new key derivation settings, after checking the master password. The
  /// backup of the previous version is removed: no copy with the weaker settings stays behind.
  Future<void> updateSecuritySettings(
    VaultSecuritySettings security, {
    required String masterPassword,
  }) async {
    _verifyMasterPassword(masterPassword);
    kdbxService.applySecuritySettings(session.openVault.kdbxFile, security);
    await _saveWithoutBackup();
  }

  bool get usesNativeArgon2 => kdbxService.usesNativeArgon2;

  /*===========*/
  /* UTILITIES */
  /*===========*/
  /// Saves the vault, then deletes the backup made of the previous version.
  Future<void> _saveWithoutBackup() async {
    await save();
    await fileRepository.deleteBackup(session.openVault.file);
  }

  /// A new file means a new biometric key and a new synchronisation history.
  Future<void> _resetDeviceState() async {
    await biometricUnlock.disableIfEnabled();
    await syncRepository.saveMetadata(const SyncMetadata());
  }

  Future<void> _markLocalChanges() async {
    final metadata = await syncRepository.getMetadata();
    await syncRepository.saveMetadata(metadata.copyWith(hasLocalChanges: true));
  }
}
