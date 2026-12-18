import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';

final _logger = Logger('AppConfig');

/// Configuration values known at compile time.
abstract class CompiledAppConfig {
  /*
   * Production values: the Android release is built without any --dart-define, by the CI as by
   * F-Droid, which rebuilds it from the source code. A local build targets the local services
   * with `--dart-define-from-file=.env` (see .env.example), and the web image with the
   * `assets/.env` file it serves (see docker-compose.yml).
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
  /// 1) web version only: the optional `.env` file served next to the application,
  ///    so that one image can target other servers
  /// 2) values passed at compile time with `--dart-define` (or `--dart-define-from-file=.env`)
  /// 3) production values written in [CompiledAppConfig]
  ///
  /// A release build refuses a server URL that is not https: the JWT and the vault
  /// would otherwise travel in clear on the network. A web page served by the
  /// computer itself is the exception: it is the web image tried before being
  /// deployed, next to the local servers.
  static Future<void> load() async {
    final runtimeValues = await _loadWebRuntimeValues();

    appName = runtimeValues['APP_NAME'] ?? CompiledAppConfig.appName;
    authUrl = runtimeValues['AUTH_URL'] ?? CompiledAppConfig.authUrl;
    syncUrl = runtimeValues['SYNC_URL'] ?? CompiledAppConfig.syncUrl;
    localization =
        runtimeValues['LOCALIZATION'] ?? CompiledAppConfig.localization;

    final isRelease = kReleaseMode && !_isServedByThisComputer();
    requireHttpsInRelease('AUTH_URL', authUrl, isRelease: isRelease);
    requireHttpsInRelease('SYNC_URL', syncUrl, isRelease: isRelease);

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      appVersion = '${packageInfo.version}+${packageInfo.buildNumber}';
    } catch (error) {
      _logger.warning('Unable to read the application version: $error');
    }
  }

  /// The values of the `.env` file served next to the web version, empty values left
  /// out. Nothing on the other platforms, and nothing when the file is not served.
  static Future<Map<String, String>> _loadWebRuntimeValues() async {
    if (!kIsWeb) {
      return const {};
    }

    try {
      await dotenv.load(fileName: _webRuntimeFileName, isOptional: true);
    } catch (error) {
      _logger.warning('Runtime configuration unreadable: $error');
      return const {};
    }

    return {
      for (final entry in dotenv.env.entries)
        if (entry.value.trim().isNotEmpty) entry.key: entry.value.trim(),
    };
  }

  /// Read by the browser at `assets/.env`, next to the other assets: the deployment
  /// mounts it there (see docker-compose.yml).
  static const String _webRuntimeFileName = '.env';

  /// True when the web page comes from the computer itself.
  static bool _isServedByThisComputer() {
    if (!kIsWeb) {
      return false;
    }

    return const {'localhost', '127.0.0.1', '::1'}.contains(Uri.base.host);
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
