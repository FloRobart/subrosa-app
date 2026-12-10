import 'package:flutter/services.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';

/// Texts of the biometric prompt shown by Android.
class BiometricPromptTexts {
  const BiometricPromptTexts({
    required this.title,
    required this.subtitle,
    required this.negativeButton,
  });

  final String title;
  final String subtitle;
  final String negativeButton;

  Map<String, String> toArguments() {
    return {
      'title': title,
      'subtitle': subtitle,
      'negativeButton': negativeButton,
    };
  }
}

/// The composite key of the vault kept by the Android Keystore (BiometricKeyChannel.kt).
///
/// The key is encrypted by a Keystore key that only works for one operation after a strong
/// biometric authentication: every read shows the prompt of the system, bound to the
/// decryption. Nothing stays decrypted between two unlocks, even while the application
/// keeps running, and the key becomes unusable when the enrolled biometrics change.
class BiometricKeyChannel {
  const BiometricKeyChannel();

  static const MethodChannel _channel = MethodChannel(
    'fr.subrosa.app/biometric_key',
  );

  /* Error codes sent by the native side */
  static const String _cancelledCode = 'cancelled';
  static const String _invalidatedCode = 'invalidated';
  static const String _unavailableCode = 'unavailable';

  /// Saves [key] behind the biometrics, after the prompt.
  /// Throws [BiometricCancelledException] when the user does not authenticate and
  /// [BiometricUnavailableException] when the device has no strong biometrics.
  Future<void> storeKey(Uint8List key, BiometricPromptTexts texts) async {
    try {
      await _channel.invokeMethod<void>('storeKey', {
        'key': key,
        ...texts.toArguments(),
      });
    } on PlatformException catch (error) {
      throw _storeErrorOf(error);
    }
  }

  /// Reads the key, after the prompt.
  /// Throws [BiometricCancelledException] when the user does not authenticate, and
  /// [BiometricKeyInvalidatedException] when the key cannot be used any more.
  Future<Uint8List> readKey(BiometricPromptTexts texts) async {
    final Uint8List? key;
    try {
      key = await _channel.invokeMethod<Uint8List>(
        'readKey',
        texts.toArguments(),
      );
    } on PlatformException catch (error) {
      throw _readErrorOf(error);
    }

    if (key == null) {
      throw const BiometricKeyInvalidatedException();
    }
    return key;
  }

  /// Forgets the key. Never shows a prompt.
  Future<void> deleteKey() async {
    try {
      await _channel.invokeMethod<void>('deleteKey');
    } on PlatformException {
      /* Nothing to keep: the key is unusable without the biometrics anyway */
    }
  }

  static Exception _storeErrorOf(PlatformException error) {
    if (error.code == _cancelledCode) {
      return const BiometricCancelledException();
    }

    return const BiometricUnavailableException();
  }

  /// Only a key the Keystore can no longer use is reported as invalidated, which disables
  /// the biometric unlock. Any other error (cancellation, delay, lockout, sensor busy)
  /// leaves the key in place for the next unlock: the master password stays available.
  static Exception _readErrorOf(PlatformException error) {
    final keyIsUnusable =
        error.code == _invalidatedCode || error.code == _unavailableCode;
    if (keyIsUnusable) {
      return const BiometricKeyInvalidatedException();
    }

    return const BiometricCancelledException();
  }
}
