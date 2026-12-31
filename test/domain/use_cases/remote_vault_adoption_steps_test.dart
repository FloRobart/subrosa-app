import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

import '../../helpers/fake_sync_repository.dart';
import '../../helpers/test_container.dart';

/// Getting a vault of the server tells each of its steps, for the screen to show them.
void main() {
  const masterPassword = 'correct horse battery staple';

  late FakeSyncServer server;
  late ProviderContainer newDevice;
  late RemoteVault remote;
  late List<RemoteVaultAdoptionStep> steps;

  setUp(() async {
    server = FakeSyncServer();
    final firstDevice = createTestContainer(server: server);
    await logInAndEnableSync(firstDevice);
    await firstDevice
        .read(vaultUseCaseProvider)
        .createVault(masterPassword: masterPassword, security: fastSecurity);
    await firstDevice.read(syncUseCaseProvider).synchronize();

    newDevice = createTestContainer(server: server);
    await logIn(newDevice);
    remote = server.vaults.values.single.toRemote();
    steps = [];
  });

  Future<RemoteVaultAdoption> getVault({String password = masterPassword}) {
    return newDevice
        .read(syncUseCaseProvider)
        .adoptRemoteVault(remote, password, onStep: steps.add);
  }

  Future<void> expectNothingSavedOnTheDevice() async {
    final files = newDevice.read(vaultFileRepositoryProvider);
    expect(await files.getConfiguredFile(), isNull);
  }

  test('tells every step, in their order', () async {
    expect(await getVault(), RemoteVaultAdoption.downloaded);

    expect(steps, RemoteVaultAdoptionStep.values);
  });

  test('stops at the download when the server is out of reach', () async {
    server.isOffline = true;

    await expectLater(getVault(), throwsA(isA<SyncOfflineException>()));

    expect(steps, [RemoteVaultAdoptionStep.downloading]);
    await expectNothingSavedOnTheDevice();
  });

  test('stops before saving anything when the password is wrong', () async {
    await expectLater(
      getVault(password: 'wrong password'),
      throwsA(isA<InvalidMasterPasswordException>()),
    );

    expect(steps, [
      RemoteVaultAdoptionStep.downloading,
      RemoteVaultAdoptionStep.decrypting,
    ]);
    await expectNothingSavedOnTheDevice();
  });
}
