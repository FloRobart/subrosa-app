import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository.dart';
import 'package:subrosa_app/data/services/security/platform_channel_service.dart';

final _logger = Logger('ClipboardService');

/// Provides the single [ClipboardService] of the application.
final clipboardServiceProvider = Provider<ClipboardService>((ref) {
  return ClipboardService(
    platformChannel: ref.read(platformChannelServiceProvider),
    settingsRepository: ref.read(settingsRepositoryProvider),
  );
});

/// Copies values to the clipboard. A secret is removed from the clipboard after the
/// delay chosen in the settings, unless the user copied something else in between, and
/// in any case when the vault locks.
///
/// On Android the removal is scheduled natively (see PlatformChannel.kt): Android 10+
/// hides the clipboard from an application without focus, so Dart could not tell whether
/// the clipboard still holds the secret. Elsewhere a Dart timer does the job.
class ClipboardService {
  ClipboardService({
    required this.platformChannel,
    required this.settingsRepository,
  });

  final PlatformChannelService platformChannel;
  final SettingsRepository settingsRepository;

  /// The removal timer of the platforms without the native removal.
  Timer? _clearTimer;

  /// True while a secret copied by [copySecret] may still be in the clipboard, whatever
  /// the delay chosen in the settings: it tells [clearSecret] whether there is work to do.
  bool _secretCopied = false;

  /// The secret of the Dart removal, compared with the clipboard before emptying it.
  String? _copiedSecret;

  /// Copies a value that is not secret, like a user name or a URL. It replaces any
  /// copied secret, so the pending removal is dropped: it would wipe this value.
  Future<void> copyText(String value) async {
    await _forgetCopiedSecret();
    await platformChannel.copyToClipboard(value, isSensitive: false);
  }

  /// Copies a secret and schedules its removal from the clipboard.
  Future<void> copySecret(String value) async {
    await _forgetCopiedSecret();
    await platformChannel.copyToClipboard(value, isSensitive: true);
    _secretCopied = true;
    _copiedSecret = value;

    final settings = await settingsRepository.getAppSettings();
    await _scheduleClear(value, settings.clipboardClearSeconds);
  }

  /// Removes any copied secret at once, called when the vault locks. Happens whatever
  /// the delay chosen in the settings, "never" included.
  Future<void> clearSecret() async {
    if (!_secretCopied) {
      return;
    }
    final copiedSecret = _copiedSecret ?? '';
    await _forgetCopiedSecret();

    final clearedNatively = await platformChannel.clearClipboard();
    if (clearedNatively) {
      return;
    }
    await _clearFromDart(copiedSecret);
  }

  /// Nothing is scheduled for the "never" choice: the secret then stays until the vault
  /// locks. The Dart timer is only used where the native removal is missing.
  Future<void> _scheduleClear(String copiedSecret, int delaySeconds) async {
    if (delaySeconds <= 0) {
      return;
    }
    final delay = Duration(seconds: delaySeconds);

    final scheduledNatively = await platformChannel.scheduleClipboardClear(
      delay,
    );
    if (scheduledNatively) {
      return;
    }
    _clearTimer = Timer(delay, () => _clearFromDart(copiedSecret));
  }

  /// Drops the pending removal, native or Dart, and forgets the secret.
  Future<void> _forgetCopiedSecret() async {
    _secretCopied = false;
    _copiedSecret = null;
    _clearTimer?.cancel();
    _clearTimer = null;
    await platformChannel.cancelClipboardClear();
  }

  /// Removal of the platforms without the native one: empties the clipboard unless it
  /// can be read and holds something else. When it cannot be read, it is emptied anyway.
  ///
  /// A browser asks the user before a page reads the clipboard: the web version empties
  /// it without reading. A browser also refuses to write to the clipboard while the page
  /// is not in front: the secret then stays until the user empties it.
  Future<void> _clearFromDart(String copiedSecret) async {
    _secretCopied = false;
    _copiedSecret = null;
    _clearTimer = null;

    if (!kIsWeb && await _clipboardHoldsAnotherValue(copiedSecret)) {
      return;
    }

    try {
      await Clipboard.setData(const ClipboardData(text: ''));
    } on PlatformException catch (error) {
      _logger.warning('Clipboard not emptied: ${error.code}');
    }
  }

  Future<bool> _clipboardHoldsAnotherValue(String copiedSecret) async {
    try {
      final current = await Clipboard.getData(Clipboard.kTextPlain);
      final currentText = current?.text;
      return currentText != null && currentText != copiedSecret;
    } on PlatformException catch (error) {
      _logger.fine('Clipboard unreadable, emptied anyway: ${error.code}');
      return false;
    } on MissingPluginException {
      _logger.fine('Clipboard unreadable, emptied anyway');
      return false;
    }
  }
}
