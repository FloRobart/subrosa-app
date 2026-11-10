import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/app_config.dart';

void main() {
  group('AppConfig.requireHttpsInRelease', () {
    test('refuses a clear text server in a release build', () {
      expect(
        () => AppConfig.requireHttpsInRelease('SYNC_URL', 'http://sync.example.com', isRelease: true),
        throwsStateError,
      );
      expect(
        () => AppConfig.requireHttpsInRelease('SYNC_URL', 'not a url', isRelease: true),
        throwsStateError,
      );
    });

    test('accepts https in a release build and anything in a debug build', () {
      AppConfig.requireHttpsInRelease('SYNC_URL', 'https://sync.example.com', isRelease: true);
      AppConfig.requireHttpsInRelease('SYNC_URL', 'http://localhost:26102', isRelease: false);
    });
  });
}
