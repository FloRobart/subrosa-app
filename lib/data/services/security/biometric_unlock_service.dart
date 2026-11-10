import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository.dart';
import 'package:subrosa_app/data/services/security/biometric_key_store.dart';
import 'package:subrosa_app/data/services/security/biometric_service.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';

/// Provides the single [BiometricUnlockService] of the application.
final biometricUnlockServiceProvider = Provider<BiometricUnlockService>((ref) {
  return BiometricUnlockService(
    keyStore: ref.read(biometricKeyStoreProvider),
    biometricService: ref.read(biometricServiceProvider),
    settingsRepository: ref.read(settingsRepositoryProvider),
  );
});

/// The biometric unlock as a whole: the key of the vault kept behind the biometrics of
/// the device, and the setting that says whether the user enabled it. Shared by the
/// vault use case and by the synchronisation, which may change the master password.
class BiometricUnlockService {
  BiometricUnlockService({
    required this.keyStore,
    required this.biometricService,
    required this.settingsRepository,
  });

  final BiometricKeyStore keyStore;
  final BiometricService biometricService;
  final SettingsRepository settingsRepository;

  static const String _reason = 'Déverrouiller SubRosa';

  Future<bool> isEnabled() async {
    final settings = await settingsRepository.getAppSettings();
    return settings.biometricUnlockEnabled;
  }

  /// True when the user enabled the biometric unlock and the device can do it. The key
  /// itself is not touched: on Android, reaching it already shows the biometric prompt.
  Future<bool> canUnlock() async {
    if (!await isEnabled()) {
      return false;
    }

    return biometricService.isAvailable();
  }

  /// Saves the key of [credentials] behind the biometrics of the device.
  /// Throws [BiometricUnavailableException] or [BiometricCancelledException].
  Future<void> enable(Credentials credentials) async {
    final available = await biometricService.isAvailable();
    if (!available) {
      throw const BiometricUnavailableException();
    }

    await keyStore.storeKey(credentials.getHash(), reason: _reason);
    await _saveSetting(enabled: true);
  }

  Future<void> disable() async {
    await keyStore.deleteKey();
    await _saveSetting(enabled: false);
  }

  /// Disables the biometric unlock when it is enabled. Deleting the key may show the
  /// biometric prompt on Android, so nothing is done when it is already disabled.
  Future<void> disableIfEnabled() async {
    if (await isEnabled()) {
      await disable();
    }
  }

  /// Reads the key after the biometric authentication. Throws
  /// [BiometricCancelledException], or [BiometricKeyInvalidatedException] when the key
  /// became unusable: the biometric unlock is then disabled until the user enables it again.
  Future<Uint8List> readKey() async {
    try {
      return await keyStore.readKey(reason: _reason);
    } on BiometricKeyInvalidatedException {
      await disable();
      rethrow;
    }
  }

  /// The master password changed: the saved key opens the old one. It is replaced, or
  /// the biometric unlock is dropped when the user does not authenticate.
  Future<void> replaceKey(Credentials newCredentials) async {
    if (!await isEnabled()) {
      return;
    }

    try {
      await keyStore.storeKey(newCredentials.getHash(), reason: _reason);
    } on BiometricCancelledException {
      await disable();
    } on BiometricUnavailableException {
      await disable();
    }
  }

  Future<void> _saveSetting({required bool enabled}) async {
    final settings = await settingsRepository.getAppSettings();
    await settingsRepository.saveAppSettings(
      settings.copyWith(biometricUnlockEnabled: enabled),
    );
  }
}
