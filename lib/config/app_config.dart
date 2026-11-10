import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:subrosa_app/config/assets.dart';

final _logger = Logger('AppConfig');

/// Configuration values known at compile time, passed with `--dart-define`.
abstract class CompiledAppConfig {
  static const String fallbackAppName = 'SubRosa';
  static const String fallbackAuthUrl = 'http://localhost:26001';
  static const String fallbackSyncUrl = 'http://localhost:26102';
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
  /// 1) optional `.env` file bundled as an asset and read by flutter_dotenv
  /// 2) values passed at compile time with `--dart-define`
  /// 3) hard coded fallback values
  ///
  /// A release build refuses a server URL that is not https: the JWT and the vault
  /// would otherwise travel in clear on the network.
  static Future<void> load() async {
    final overrides = await _loadRuntimeOverrides();

    appName = _resolveConfigValue(
      key: 'APP_NAME',
      compileTimeValue: CompiledAppConfig.appName,
      overrides: overrides,
    );
    authUrl = _resolveConfigValue(
      key: 'AUTH_URL',
      compileTimeValue: CompiledAppConfig.authUrl,
      overrides: overrides,
    );
    syncUrl = _resolveConfigValue(
      key: 'SYNC_URL',
      compileTimeValue: CompiledAppConfig.syncUrl,
      overrides: overrides,
    );
    localization = _resolveConfigValue(
      key: 'LOCALIZATION',
      compileTimeValue: CompiledAppConfig.localization,
      overrides: overrides,
    );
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
  static void requireHttpsInRelease(String key, String url, {bool isRelease = kReleaseMode}) {
    if (!isRelease) {
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      throw StateError('$key must be an https URL in a release build, got: $url');
    }
  }

  /// Reads the optional runtime overrides of the `.env` asset.
  static Future<Map<String, String>> _loadRuntimeOverrides() async {
    final overrides = <String, String>{};

    try {
      await dotenv.load(fileName: Assets.dotEnvPath, isOptional: true);
      overrides.addAll(dotenv.env);
    } catch (error) {
      _logger.warning('Unable to load the .env file: $error');
    }

    return overrides;
  }

  /// Resolves a configuration value, a runtime override wins over the compile time value.
  static String _resolveConfigValue({
    required String key,
    required String compileTimeValue,
    required Map<String, String> overrides,
  }) {
    final runtimeValue = overrides[key]?.trim();
    if (runtimeValue != null && runtimeValue.isNotEmpty) {
      return runtimeValue;
    }

    return compileTimeValue;
  }
}
