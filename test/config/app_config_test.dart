import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/app_config.dart';

void main() {
  group('AppConfig.requireHttpsInRelease', () {
    test('refuses a clear text server in a release build', () {
      expect(
        () => AppConfig.requireHttpsInRelease(
          'SYNC_URL',
          'http://sync.example.com',
          isRelease: true,
        ),
        throwsStateError,
      );
      expect(
        () => AppConfig.requireHttpsInRelease(
          'SYNC_URL',
          'not a url',
          isRelease: true,
        ),
        throwsStateError,
      );
    });

    test('accepts https in a release build and anything in a debug build', () {
      AppConfig.requireHttpsInRelease(
        'SYNC_URL',
        'https://sync.example.com',
        isRelease: true,
      );
      AppConfig.requireHttpsInRelease(
        'SYNC_URL',
        'http://localhost:26102',
        isRelease: false,
      );
    });
  });

  group('CompiledAppConfig', () {
    /* The CI and F-Droid build the release without any --dart-define: the fallback values
       are the production servers, which a release build must accept */
    test('falls back to the production servers, in https', () {
      AppConfig.requireHttpsInRelease(
        'AUTH_URL',
        CompiledAppConfig.fallbackAuthUrl,
        isRelease: true,
      );
      AppConfig.requireHttpsInRelease(
        'SYNC_URL',
        CompiledAppConfig.fallbackSyncUrl,
        isRelease: true,
      );
    });
  });
}
