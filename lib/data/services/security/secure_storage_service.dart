import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';

final _logger = Logger('SecureStorageService');

/// Provides an instance of [SecureStorageService].
final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return const SecureStorageService();
});

/// Small values that must never be readable by another application: they are
/// encrypted by the platform (Android Keystore, Windows DPAPI, Linux Secret Service).
///
/// On Linux the Secret Service is a separate program (gnome-keyring, KWallet) reached
/// over D-Bus: when none runs, or when its keyring is locked, every access fails. Such
/// a failure is reported as a [SecureStorageUnavailableException], so that the callers
/// can explain it to the user instead of crashing.
class SecureStorageService {
  const SecureStorageService();

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  /// Throws [SecureStorageUnavailableException] when the storage cannot be reached.
  Future<String?> read(String key) {
    return _guard(() => _storage.read(key: key));
  }

  /// Throws [SecureStorageUnavailableException] when the storage cannot be reached.
  Future<void> write(String key, String value) {
    return _guard(() => _storage.write(key: key, value: value));
  }

  /// Throws [SecureStorageUnavailableException] when the storage cannot be reached.
  Future<void> delete(String key) {
    return _guard(() => _storage.delete(key: key));
  }

  /// Runs [action] and translates the errors of the platform. The key and the value
  /// are never logged: they may hold a secret.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException catch (error) {
      _logger.warning('Secure storage unavailable: ${error.code}');
      throw SecureStorageUnavailableException(error.code);
    } on MissingPluginException {
      _logger.warning('Secure storage not implemented on this platform');
      throw const SecureStorageUnavailableException('MissingPlugin');
    }
  }
}
