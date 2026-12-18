import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/utils/platform_info.dart';

final _logger = Logger('BiometricService');

/// Provides an instance of [BiometricService].
final biometricServiceProvider = Provider<BiometricService>((ref) {
  return BiometricService(LocalAuthentication());
});

/// Fingerprint or face authentication of the device.
///
/// The local_auth plugin has an implementation on Android, iOS, macOS and Windows
/// (Windows Hello) but none on Linux nor in a browser: there, every call would raise
/// instead of answering. The plugin is therefore never asked on an unsupported platform,
/// and the biometric unlock is simply never offered.
class BiometricService {
  BiometricService(this._localAuthentication, {bool? platformSupported})
    : _platformSupported = platformSupported ?? platformSupportsBiometrics;

  final LocalAuthentication _localAuthentication;

  /// Whether the plugin can work on the current platform. Only the tests replace it.
  final bool _platformSupported;

  /// True on the platforms where the local_auth plugin has an implementation.
  static bool get platformSupportsBiometrics {
    return PlatformInfo.isAndroid ||
        PlatformInfo.isIOS ||
        PlatformInfo.isMacOS ||
        PlatformInfo.isWindows;
  }

  /// True when the device has an enrolled biometric that the application can use.
  Future<bool> isAvailable() async {
    if (!_platformSupported) {
      return false;
    }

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
      /* A platform without biometric support throws instead of answering false */
      _logger.warning('Biometrics unavailable: $error');
      return false;
    }
  }

  /// Asks the user to authenticate. Returns false when they cancel or fail, and on a
  /// platform without biometrics.
  Future<bool> authenticate(String reason) async {
    if (!_platformSupported) {
      return false;
    }

    try {
      return await _localAuthentication.authenticate(
        localizedReason: reason,
        options: AuthenticationOptions(
          /* The Windows plugin throws on this option: Windows Hello always offers its
             PIN too, which is bound to the device like the face or the fingerprint */
          biometricOnly: !PlatformInfo.isWindows,
          stickyAuth: true,
        ),
      );
    } catch (error) {
      _logger.warning('Biometric authentication failed: $error');
      return false;
    }
  }
}
