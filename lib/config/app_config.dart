import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';

final _logger = Logger('AppConfig');

/// Configuration values known at compile time.
abstract class CompiledAppConfig {
  /*
   * Production values: the Android release is built without any --dart-define, by the CI as by
   * F-Droid, which rebuilds it from the source code. A local build targets the local services
   * with `--dart-define-from-file=.env` (see .env.example).
   */
  static const String fallbackAppName = 'SubRosa';
  static const String fallbackAuthUrl = 'https://api.floraccess.florobart.fr';
  static const String fallbackSyncUrl = 'https://api.subrosa.florobart.fr';
  static const String fallbackLocalization = 'fr_FR';

  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: fallbackAppName,
  );
  static const String authUrl = String.fromEnvironment(
    'AUTH_URL',
    defaultValue: fallbackAuthUrl,
  );
  static const String syncUrl = String.fromEnvironment(
    'SYNC_URL',
    defaultValue: fallbackSyncUrl,
  );
  static const String localization = String.fromEnvironment(
    'LOCALIZATION',
    defaultValue: fallbackLocalization,
  );
}

/// Global configuration of the application, loaded once at startup.
class AppConfig {
  static late final String appName;
  static late final String authUrl;
  static late final String syncUrl;
  static late final String localization;
  static String appVersion = 'Inconnue';

  /// Loads the configuration values in this order of priority:
  /// 1) values passed at compile time with `--dart-define` (or `--dart-define-from-file=.env`)
  /// 2) production values written in [CompiledAppConfig]
  ///
  /// A release build refuses a server URL that is not https: the JWT and the vault
  /// would otherwise travel in clear on the network.
  static Future<void> load() async {
    appName = CompiledAppConfig.appName;
    authUrl = CompiledAppConfig.authUrl;
    syncUrl = CompiledAppConfig.syncUrl;
    localization = CompiledAppConfig.localization;

    requireHttpsInRelease('AUTH_URL', authUrl);
    requireHttpsInRelease('SYNC_URL', syncUrl);

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      appVersion = '${packageInfo.version}+${packageInfo.buildNumber}';
    } catch (error) {
      _logger.warning('Unable to read the application version: $error');
    }
  }

  /// Throws [StateError] when [url] is not https and the build is a release one.
  /// Visible for the tests, which run in debug mode.
  @visibleForTesting
  static void requireHttpsInRelease(
    String key,
    String url, {
    bool isRelease = kReleaseMode,
  }) {
    if (!isRelease) {
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      throw StateError(
        '$key must be an https URL in a release build, got: $url',
      );
    }
  }
}
