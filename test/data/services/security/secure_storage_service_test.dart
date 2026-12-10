import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/services/security/secure_storage_service.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// The channel of the flutter_secure_storage plugin, mocked in place of the platform.
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  const service = SecureStorageService();

  void mockPlugin(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
  }

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('SecureStorageService', () {
    test('reads, writes and deletes through the plugin', () async {
      final values = <String, String>{};
      mockPlugin((call) async {
        final arguments = call.arguments as Map<Object?, Object?>;
        final key = arguments['key'] as String;
        switch (call.method) {
          case 'write':
            values[key] = arguments['value'] as String;
            return null;
          case 'read':
            return values[key];
          case 'delete':
            values.remove(key);
            return null;
          default:
            return null;
        }
      });

      await service.write('jwt', 'token');
      expect(await service.read('jwt'), 'token');

      await service.delete('jwt');
      expect(await service.read('jwt'), isNull);
    });

    test('reports a Linux desktop without a keyring as unavailable', () async {
      /* What flutter_secure_storage_linux answers when no Secret Service runs */
      mockPlugin((call) async {
        throw PlatformException(
          code: 'Libsecret error',
          message: 'no such service',
        );
      });

      await expectLater(
        service.read('jwt'),
        throwsA(isA<SecureStorageUnavailableException>()),
      );
      await expectLater(
        service.write('jwt', 'token'),
        throwsA(isA<SecureStorageUnavailableException>()),
      );
      await expectLater(
        service.delete('jwt'),
        throwsA(isA<SecureStorageUnavailableException>()),
      );
    });

    test('reports a platform without the plugin as unavailable', () async {
      /* No handler at all: the channel answers like a platform without the plugin */
      await expectLater(
        service.read('jwt'),
        throwsA(isA<SecureStorageUnavailableException>()),
      );
    });
  });
}
