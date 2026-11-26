import 'dart:typed_data';

import 'package:local_auth/local_auth.dart';
import 'package:subrosa_app/data/services/security/biometric_key_store.dart';
import 'package:subrosa_app/data/services/security/biometric_service.dart';
import 'package:subrosa_app/data/services/security/secure_storage_service.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';

/// Secure storage kept in memory.
class FakeSecureStorageService extends SecureStorageService {
  FakeSecureStorageService() : super();

  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

/// Biometrics that always succeed.
class FakeBiometricService extends BiometricService {
  FakeBiometricService() : super(LocalAuthentication());

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> authenticate(String reason) async => true;
}

/// Biometric key kept in memory, without any prompt. Set [invalidated] to simulate a
/// Keystore key made unusable by a change of the enrolled biometrics, and
/// [cancelsPrompt] to simulate a user who does not authenticate.
class FakeBiometricKeyStore extends BiometricKeyStore {
  FakeBiometricKeyStore() : super(biometricService: FakeBiometricService());

  Uint8List? storedKey;
  bool invalidated = false;
  bool cancelsPrompt = false;

  @override
  Future<void> storeKey(Uint8List keyHash, {required String reason}) async {
    storedKey = keyHash;
    invalidated = false;
  }

  @override
  Future<Uint8List> readKey({required String reason}) async {
    if (cancelsPrompt) {
      throw const BiometricCancelledException();
    }

    final key = storedKey;
    if (key == null || invalidated) {
      throw const BiometricKeyInvalidatedException();
    }

    return key;
  }

  @override
  Future<void> deleteKey() async {
    storedKey = null;
  }
}
