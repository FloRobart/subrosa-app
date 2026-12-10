import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:subrosa_app/data/services/security/biometric_service.dart';

/// A local_auth plugin answering like a phone with an enrolled fingerprint, counting
/// the calls that reach it.
class _FakeLocalAuthentication extends LocalAuthentication {
  int calls = 0;

  @override
  Future<bool> isDeviceSupported() async {
    calls += 1;
    return true;
  }

  @override
  Future<bool> get canCheckBiometrics async {
    calls += 1;
    return true;
  }

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async {
    calls += 1;
    return [BiometricType.strong];
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<Object> authMessages = const <Object>[],
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async {
    calls += 1;
    return true;
  }
}

/// A local_auth plugin without any implementation, as on a Linux desktop.
class _MissingLocalAuthentication extends LocalAuthentication {
  @override
  Future<bool> isDeviceSupported() async {
    throw UnimplementedError('isDeviceSupported() has not been implemented.');
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<Object> authMessages = const <Object>[],
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async {
    throw UnimplementedError('authenticate() has not been implemented.');
  }
}

void main() {
  group('BiometricService on a supported platform', () {
    test('asks the plugin and reports the enrolled biometrics', () async {
      final plugin = _FakeLocalAuthentication();
      final service = BiometricService(plugin, platformSupported: true);

      expect(await service.isAvailable(), isTrue);
      expect(await service.authenticate('Déverrouiller'), isTrue);
      expect(plugin.calls, 4);
    });

    test('answers false instead of raising when the plugin throws', () async {
      final service = BiometricService(
        _MissingLocalAuthentication(),
        platformSupported: true,
      );

      expect(await service.isAvailable(), isFalse);
      expect(await service.authenticate('Déverrouiller'), isFalse);
    });
  });

  group('BiometricService on a platform without the plugin (Linux)', () {
    test('never asks the plugin and never offers the biometrics', () async {
      final plugin = _FakeLocalAuthentication();
      final service = BiometricService(plugin, platformSupported: false);

      expect(await service.isAvailable(), isFalse);
      expect(await service.authenticate('Déverrouiller'), isFalse);
      expect(plugin.calls, 0);
    });
  });

  test(
    'a Linux host is a platform without the plugin',
    () => expect(BiometricService.platformSupportsBiometrics, isFalse),
    skip: !Platform.isLinux,
  );
}
