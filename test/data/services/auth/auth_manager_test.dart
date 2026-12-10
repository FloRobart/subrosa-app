import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/secure_storage_keys.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/security/secure_storage_service.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';

import '../../../helpers/fake_services.dart';
import '../../../helpers/test_container.dart';

/// A secure storage that can be cut off, like a Linux desktop whose keyring stops.
class _SwitchableSecureStorageService extends FakeSecureStorageService {
  bool available = true;

  void _checkAvailable() {
    if (!available) {
      throw const SecureStorageUnavailableException('Libsecret error');
    }
  }

  @override
  Future<String?> read(String key) async {
    _checkAvailable();
    return super.read(key);
  }

  @override
  Future<void> write(String key, String value) async {
    _checkAvailable();
    return super.write(key, value);
  }

  @override
  Future<void> delete(String key) async {
    _checkAvailable();
    return super.delete(key);
  }
}

void main() {
  ProviderContainer containerWith(SecureStorageService storage) {
    final container = ProviderContainer(
      overrides: [secureStorageServiceProvider.overrideWithValue(storage)],
    );
    addTearDown(container.dispose);

    return container;
  }

  group('AuthManager', () {
    test(
      'is authenticated at startup with a valid JWT in the secure storage',
      () async {
        final storage = _SwitchableSecureStorageService();
        storage.values[SecureStorageKeys.jwtToken] = buildFakeJwt(
          email: 'me@example.com',
        );
        final container = containerWith(storage);

        expect(container.read(authNotifierProvider), AuthStatus.unknown);
        await pumpEventQueue();

        expect(container.read(authNotifierProvider), AuthStatus.authenticated);
        expect(
          container.read(authNotifierProvider.notifier).getEmail,
          'me@example.com',
        );
      },
    );

    test(
      'starts logged out when the secure storage cannot be reached',
      () async {
        final storage = _SwitchableSecureStorageService()..available = false;
        final container = containerWith(storage);

        expect(container.read(authNotifierProvider), AuthStatus.unknown);
        await pumpEventQueue();

        expect(
          container.read(authNotifierProvider),
          AuthStatus.unauthenticated,
        );
      },
    );

    test('refuses a login whose JWT cannot be kept', () async {
      final storage = _SwitchableSecureStorageService()..available = false;
      final container = containerWith(storage);
      await pumpEventQueue();

      await expectLater(
        container
            .read(authNotifierProvider.notifier)
            .setAuthenticated(buildFakeJwt()),
        throwsA(isA<SecureStorageUnavailableException>()),
      );
      expect(container.read(authNotifierProvider), AuthStatus.unauthenticated);
    });

    test(
      'logs out even when the secure storage cannot be reached any more',
      () async {
        final storage = _SwitchableSecureStorageService();
        final container = containerWith(storage);
        await container
            .read(authNotifierProvider.notifier)
            .setAuthenticated(buildFakeJwt());
        expect(container.read(authNotifierProvider), AuthStatus.authenticated);

        storage.available = false;
        await container.read(authNotifierProvider.notifier).logout();

        expect(
          container.read(authNotifierProvider),
          AuthStatus.unauthenticated,
        );
        expect(container.read(authNotifierProvider.notifier).getJwt, isNull);
      },
    );
  });
}
