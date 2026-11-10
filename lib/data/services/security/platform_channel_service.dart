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
/// protection, the clipboard flag that hides copied secrets, and the removal of a copied
/// secret from the clipboard.
///
/// The methods returning a bool tell whether the native side did the work: false on the
/// other platforms or when the call failed, so that the caller can fall back to Flutter.
class PlatformChannelService {
  const PlatformChannelService();

  static const MethodChannel _channel = MethodChannel('fr.subrosa.app/platform');

  bool get _hasNativeSupport => !kIsWeb && Platform.isAndroid;

  /// Forbids screenshots and hides the content in the recent applications.
  Future<void> setSecureScreen(bool enabled) async {
    await _invokeNatively('setSecureScreen', {'enabled': enabled});
  }

  /// Copies a text. A sensitive text is flagged so that Android does not show it in
  /// the clipboard preview and keyboards do not keep it in their history.
  Future<void> copyToClipboard(String text, {required bool isSensitive}) async {
    final copiedNatively = await _invokeNatively('copyToClipboard', {
      'text': text,
      'isSensitive': isSensitive,
    });
    if (copiedNatively) {
      return;
    }

    await Clipboard.setData(ClipboardData(text: text));
  }

  /// Empties the clipboard at once, unless it verifiably holds something copied by
  /// another application. Any scheduled removal is dropped.
  Future<bool> clearClipboard() {
    return _invokeNatively('clearClipboard');
  }

  /// Empties the clipboard after [delay], unless the user copies something else in
  /// between. Scheduled natively so that it survives the Flutter engine and never needs
  /// to read the clipboard from Dart. A new schedule replaces the previous one.
  Future<bool> scheduleClipboardClear(Duration delay) {
    return _invokeNatively('scheduleClipboardClear', {
      'delayMs': delay.inMilliseconds,
    });
  }

  /// Drops the removal scheduled by [scheduleClipboardClear].
  Future<bool> cancelClipboardClear() {
    return _invokeNatively('cancelClipboardClear');
  }

  /// Calls a native method. False when the native side is missing or failed: the
  /// arguments are never logged, they may hold a secret.
  Future<bool> _invokeNatively(String method, [Map<String, Object?>? arguments]) async {
    if (!_hasNativeSupport) {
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
