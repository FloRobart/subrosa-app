import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

final _logger = Logger('PlatformChannelService');

/// Provides an instance of [PlatformChannelService].
final platformChannelServiceProvider = Provider<PlatformChannelService>((ref) {
  return const PlatformChannelService();
});

/// Native features implemented in the Android project (PlatformChannel.kt): the screen
/// protection, the clipboard flag that hides copied secrets, the removal of a copied
/// secret from the clipboard, and the alarm that locks the vault left in the background.
/// The runners of Windows and Linux only implement the copy to the clipboard (see
/// `secure_clipboard` in `windows/runner` and `linux/runner`).
///
/// The methods returning a bool tell whether the native side did the work: false on the
/// other platforms or when the call failed, so that the caller can fall back to Flutter.
class PlatformChannelService {
  const PlatformChannelService();

  static const MethodChannel _channel = MethodChannel(
    'fr.subrosa.app/platform',
  );

  /// Method called by the native side when the alarm of the background lock fires.
  static const String _backgroundLockMethod = 'lockAfterBackgroundDelay';

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  bool get _copiesNatively =>
      !kIsWeb && (Platform.isAndroid || Platform.isWindows || Platform.isLinux);

  /// Forbids screenshots and hides the content in the recent applications.
  Future<void> setSecureScreen(bool enabled) async {
    await _invokeNatively('setSecureScreen', {
      'enabled': enabled,
    }, isAvailable: _isAndroid);
  }

  /// Copies a text. A sensitive text is flagged so that it stays out of the histories:
  /// on Android the clipboard preview and the keyboards, on Windows the clipboard
  /// history (Win+V) and the cloud clipboard, on Linux the clipboard managers that honour
  /// the password manager hint, like Klipper of KDE.
  Future<void> copyToClipboard(String text, {required bool isSensitive}) async {
    final copiedNatively = await _invokeNatively('copyToClipboard', {
      'text': text,
      'isSensitive': isSensitive,
    }, isAvailable: _copiesNatively);
    if (copiedNatively) {
      return;
    }

    await Clipboard.setData(ClipboardData(text: text));
  }

  /// Empties the clipboard at once, unless it verifiably holds something copied by
  /// another application. Any scheduled removal is dropped.
  Future<bool> clearClipboard() {
    return _invokeNatively('clearClipboard', null, isAvailable: _isAndroid);
  }

  /// Empties the clipboard after [delay], unless the user copies something else in
  /// between. Scheduled natively so that it survives the Flutter engine and never needs
  /// to read the clipboard from Dart. A new schedule replaces the previous one.
  Future<bool> scheduleClipboardClear(Duration delay) {
    return _invokeNatively('scheduleClipboardClear', {
      'delayMs': delay.inMilliseconds,
    }, isAvailable: _isAndroid);
  }

  /// Drops the removal scheduled by [scheduleClipboardClear].
  Future<bool> cancelClipboardClear() {
    return _invokeNatively(
      'cancelClipboardClear',
      null,
      isAvailable: _isAndroid,
    );
  }

  /// The SHA-256 digests, in lowercase hexadecimal, of the certificates that signed the
  /// application installed as [packageName]. Empty outside of Android, when no such
  /// application is installed, or when the call failed: nothing is then proven about it.
  Future<Set<String>> signingCertificatesOf(String packageName) async {
    if (!_isAndroid) {
      return {};
    }

    try {
      final certificates = await _channel.invokeListMethod<String>(
        'getSigningCertificates',
        {'packageName': packageName},
      );
      return {...?certificates};
    } on PlatformException catch (error) {
      _logger.warning(
        'Native call getSigningCertificates failed: ${error.code}',
      );
      return {};
    } on MissingPluginException {
      _logger.warning('Native call getSigningCertificates not implemented');
      return {};
    }
  }

  /// Asks Android to wake the application after [delay] to lock the vault left in the
  /// background (see [setBackgroundLockHandler]). A timer of Dart is not enough: Android
  /// freezes the process a few seconds after it left the screen, and the clock of the
  /// timer stops while the device sleeps. A new schedule replaces the previous one.
  Future<bool> scheduleBackgroundLock(Duration delay) {
    return _invokeNatively('scheduleBackgroundLock', {
      'delayMs': delay.inMilliseconds,
    }, isAvailable: _isAndroid);
  }

  /// Drops the alarm scheduled by [scheduleBackgroundLock].
  Future<bool> cancelBackgroundLock() {
    return _invokeNatively(
      'cancelBackgroundLock',
      null,
      isAvailable: _isAndroid,
    );
  }

  /// Sets what locks the vault when the alarm of [scheduleBackgroundLock] fires, null to
  /// stop listening. Android waits for [lock] to complete before it lets the process be
  /// frozen again.
  void setBackgroundLockHandler(Future<void> Function()? lock) {
    if (lock == null) {
      _channel.setMethodCallHandler(null);
      return;
    }

    _channel.setMethodCallHandler((call) async {
      if (call.method != _backgroundLockMethod) {
        throw MissingPluginException('Unknown method ${call.method}');
      }

      await lock();
    });
  }

  /// Calls a native method. False when the native side is missing or failed: the
  /// arguments are never logged, they may hold a secret.
  Future<bool> _invokeNatively(
    String method,
    Map<String, Object?>? arguments, {
    required bool isAvailable,
  }) async {
    if (!isAvailable) {
      return false;
    }

    try {
      await _channel.invokeMethod<void>(method, arguments);
      return true;
    } on PlatformException catch (error) {
      _logger.warning('Native call $method failed: ${error.code}');
      return false;
    } on MissingPluginException {
      _logger.warning('Native call $method not implemented');
      return false;
    }
  }
}
