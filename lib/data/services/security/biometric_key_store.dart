import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:subrosa_app/config/secure_storage_keys.dart';
import 'package:subrosa_app/data/services/security/biometric_key_channel.dart';
import 'package:subrosa_app/data/services/security/biometric_service.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/utils/platform_info.dart';

/// Provides an instance of [BiometricKeyStore].
final biometricKeyStoreProvider = Provider<BiometricKeyStore>((ref) {
  return BiometricKeyStore(
    biometricService: ref.read(biometricServiceProvider),
  );
});

/// Composite key of the vault kept for the biometric unlock.
///
/// On Android the value is encrypted with a Keystore key that can only be used for one
/// operation after a strong (class 3) biometric authentication ([BiometricKeyChannel]):
/// the system shows its prompt at every write and every read, bound to the encryption
/// itself, and the key becomes unusable when the enrolled biometrics change. Nothing in
/// the application can read the value without the prompt, even while it keeps running.
///
/// On the other platforms the storage cannot be bound to the biometrics: the value is
/// encrypted by the platform (DPAPI on Windows) and [BiometricService] asks the
/// authentication (Windows Hello) before any access. Linux has no biometric plugin:
/// the biometric unlock is never offered there, so this store is never used.
class BiometricKeyStore {
  BiometricKeyStore({
    required this.biometricService,
    FlutterSecureStorage? storage,
    BiometricKeyChannel? androidKeyChannel,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _androidKeyChannel = androidKeyChannel ?? const BiometricKeyChannel();

  final BiometricService biometricService;

  /// The storage of the platform, on the computers.
  final FlutterSecureStorage _storage;

  /// The Keystore of Android, which shows the biometric prompt itself.
  final BiometricKeyChannel _androidKeyChannel;

  static const BiometricPromptTexts _androidPromptTexts = BiometricPromptTexts(
    title: 'Déverrouiller SubRosa',
    subtitle: 'Empreinte ou visage',
    negativeButton: 'Annuler',
  );

  /*=======*/
  /* WRITE */
  /*=======*/
  /// Saves [keyHash] behind the biometrics.
  /// Throws [BiometricCancelledException] when the user does not authenticate and
  /// [BiometricUnavailableException] when the platform cannot protect the key.
  Future<void> storeKey(Uint8List keyHash, {required String reason}) async {
    if (PlatformInfo.isAndroid) {
      return _androidKeyChannel.storeKey(keyHash, _androidPromptTexts);
    }

    await _authenticate(reason);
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
    if (PlatformInfo.isAndroid) {
      return _androidKeyChannel.readKey(_androidPromptTexts);
    }

    await _authenticate(reason);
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
    if (PlatformInfo.isAndroid) {
      return _androidKeyChannel.deleteKey();
    }

    try {
      await _storage.delete(key: SecureStorageKeys.biometricVaultKey);
    } on PlatformException {
      /* Nothing to keep: the key is unusable without the biometrics anyway */
    }
  }

  /*===========*/
  /* UTILITIES */
  /*===========*/
  /// Asks the authentication of the platform (Windows Hello) before any access.
  Future<void> _authenticate(String reason) async {
    final authenticated = await biometricService.authenticate(reason);
    if (!authenticated) {
      throw const BiometricCancelledException();
    }
  }

  /// Any error of the storage of the platform means [onFailure].
  Future<T> _translateErrors<T>(
    Future<T> Function() action, {
    required Exception onFailure,
  }) async {
    try {
      return await action();
    } on PlatformException {
      throw onFailure;
    }
  }
}
