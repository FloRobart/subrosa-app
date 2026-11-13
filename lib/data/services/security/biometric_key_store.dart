import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:subrosa_app/config/secure_storage_keys.dart';
import 'package:subrosa_app/data/services/security/biometric_service.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';

/// Provides an instance of [BiometricKeyStore].
final biometricKeyStoreProvider = Provider<BiometricKeyStore>((ref) {
  return BiometricKeyStore(biometricService: ref.read(biometricServiceProvider));
});

/// Composite key of the vault kept for the biometric unlock.
///
/// On Android the value is encrypted with a Keystore key that can only be used after a
/// strong (class 3) biometric authentication: the platform shows the prompt itself when
/// the value is written or read, and the key becomes unusable when the enrolled
/// biometrics change. Nothing in the application can read the value without the prompt.
///
/// On the other platforms the storage cannot be bound to the biometrics: the value is
/// encrypted by the platform (DPAPI on Windows) and [BiometricService] asks the
/// authentication (Windows Hello) before any access. Linux has no biometric plugin:
/// the biometric unlock is never offered there, so this store is never used.
class BiometricKeyStore {
  BiometricKeyStore({
    required this.biometricService,
    FlutterSecureStorage? storage,
  }) : _storage = storage ?? _biometricStorage;

  final BiometricService biometricService;
  final FlutterSecureStorage _storage;

  /// A dedicated namespace: the JWT and the other values stay readable without biometrics.
  static const FlutterSecureStorage _biometricStorage = FlutterSecureStorage(
    aOptions: AndroidOptions.biometric(
      enforceBiometrics: true,
      biometricType: AndroidBiometricType.strongBiometricOnly,
      storageNamespace: 'subrosa_biometric',
      biometricPromptTitle: 'Déverrouiller SubRosa',
      biometricPromptSubtitle: 'Empreinte ou visage',
      biometricPromptNegativeButton: 'Annuler',
    ),
  );

  /// Error codes of the Android biometric prompt meaning that the user dismissed it or
  /// is locked out for a while: the password remains available.
  static const Set<int> _dismissedPromptCodes = {5, 7, 9, 10, 13};

  static final RegExp _promptErrorPattern = RegExp(r'Biometric authentication error \[(\d+)\]');

  /// Android shows its own prompt when the Keystore key is used.
  bool get _platformAsksBiometrics => Platform.isAndroid;

  /*=======*/
  /* WRITE */
  /*=======*/
  /// Saves [keyHash] behind the biometrics.
  /// Throws [BiometricCancelledException] when the user does not authenticate and
  /// [BiometricUnavailableException] when the platform cannot protect the key.
  Future<void> storeKey(Uint8List keyHash, {required String reason}) async {
    await _authenticateUnlessPlatformDoes(reason);
    await _translateErrors(
      () => _storage.write(
        key: SecureStorageKeys.biometricVaultKey,
        value: base64.encode(keyHash),
      ),
      onFailure: const BiometricUnavailableException(),
    );
  }

  /*======*/
  /* READ */
  /*======*/
  /// Reads the key after a successful authentication.
  /// Throws [BiometricCancelledException] when the user does not authenticate and
  /// [BiometricKeyInvalidatedException] when the key cannot be used any more, for
  /// example because the enrolled biometrics changed.
  Future<Uint8List> readKey({required String reason}) async {
    await _authenticateUnlessPlatformDoes(reason);
    final encoded = await _translateErrors(
      () => _storage.read(key: SecureStorageKeys.biometricVaultKey),
      onFailure: const BiometricKeyInvalidatedException(),
    );
    if (encoded == null) {
      throw const BiometricKeyInvalidatedException();
    }

    return base64.decode(encoded);
  }

  /*========*/
  /* DELETE */
  /*========*/
  /// Forgets the key. A key that cannot be reached any more is as good as deleted.
  Future<void> deleteKey() async {
    try {
      await _storage.delete(key: SecureStorageKeys.biometricVaultKey);
    } on PlatformException {
      /* Nothing to keep: the key is unusable without the biometrics anyway */
    }
  }

  /*===========*/
  /* UTILITIES */
  /*===========*/
  Future<void> _authenticateUnlessPlatformDoes(String reason) async {
    if (_platformAsksBiometrics) {
      return;
    }

    final authenticated = await biometricService.authenticate(reason);
    if (!authenticated) {
      throw const BiometricCancelledException();
    }
  }

  /// A dismissed prompt is a cancellation, any other platform error means [onFailure].
  Future<T> _translateErrors<T>(
    Future<T> Function() action, {
    required Exception onFailure,
  }) async {
    try {
      return await action();
    } on PlatformException catch (error) {
      if (_isDismissedPrompt(error)) {
        throw const BiometricCancelledException();
      }
      throw onFailure;
    }
  }

  bool _isDismissedPrompt(PlatformException error) {
    final match = _promptErrorPattern.firstMatch(error.message ?? '');
    if (match == null) {
      return false;
    }

    return _dismissedPromptCodes.contains(int.parse(match.group(1)!));
  }
}
