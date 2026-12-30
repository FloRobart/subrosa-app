import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

import 'fake_sync_repository.dart';
import 'test_container.dart';

/// Two devices which synchronise the same vault through the same server.
class TwoDevices {
  TwoDevices._(FakeSyncServer server)
    : deviceA = createTestContainer(server: server),
      deviceB = createTestContainer(server: server);

  factory TwoDevices() => TwoDevices._(FakeSyncServer());

  static const _masterPassword = 'correct horse battery staple';

  final ProviderContainer deviceA;
  final ProviderContainer deviceB;

  /// Minutes since the start of the test, so that the changes are dated in order.
  int _elapsedMinutes = 0;

  /// Device A creates a vault, fills it with [fillVault], and shares it with device B.
  Future<void> shareVault({required Future<void> Function() fillVault}) async {
    await logInAndEnableSync(deviceA);
    await logInAndEnableSync(deviceB);
    await deviceA
        .read(vaultUseCaseProvider)
        .createVault(masterPassword: _masterPassword, security: fastSecurity);
    await fillVault();
    await synchronize(deviceA);

    final syncOnB = deviceB.read(syncUseCaseProvider);
    final remote = (await syncOnB.listRemoteVaults()).single;
    await syncOnB.adoptRemoteVault(remote, _masterPassword);
  }

  /// Runs [action] a minute after the previous one.
  Future<T> aMinuteLater<T>(Future<T> Function() action) {
    _elapsedMinutes++;
    final instant = DateTime.now().toUtc().add(
      Duration(minutes: _elapsedMinutes),
    );

    return withClock(Clock.fixed(instant), action);
  }

  Future<SyncOutcome> synchronize(ProviderContainer device) =>
      aMinuteLater(() => device.read(syncUseCaseProvider).synchronize());
}
