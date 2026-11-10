import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:logging/logging.dart';

final _logger = Logger('BiometricService');

/// Provides an instance of [BiometricService].
final biometricServiceProvider = Provider<BiometricService>((ref) {
  return BiometricService(LocalAuthentication());
});

/// Fingerprint or face authentication of the device.
class BiometricService {
  BiometricService(this._localAuthentication);

  final LocalAuthentication _localAuthentication;

  /// True when the device has an enrolled biometric that the application can use.
  Future<bool> isAvailable() async {
    try {
      final isSupported = await _localAuthentication.isDeviceSupported();
      if (!isSupported) {
        return false;
      }

      final canCheck = await _localAuthentication.canCheckBiometrics;
      if (!canCheck) {
        return false;
      }

      final biometrics = await _localAuthentication.getAvailableBiometrics();
      return biometrics.isNotEmpty;
    } catch (error) {
      /* Platforms without biometric support throw instead of answering false */
      _logger.warning('Biometrics unavailable: $error');
      return false;
    }
  }

  /// Asks the user to authenticate. Returns false when they cancel or fail.
  Future<bool> authenticate(String reason) async {
    try {
      return await _localAuthentication.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } catch (error) {
      _logger.warning('Biometric authentication failed: $error');
      return false;
    }
  }
}
