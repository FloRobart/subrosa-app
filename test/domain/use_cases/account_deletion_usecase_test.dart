import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/repositories/auth/auth_repository.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/auth/auth_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/auth/account_deletion/account_deletion_usecase.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

import '../../helpers/fake_sync_repository.dart';
import '../../helpers/test_container.dart';

/// FlorAccess, deleting the account or failing with [failure] when it is set.
class FakeAuthRepository implements AuthRepository {
  int deletedAccounts = 0;
  Exception? failure;

  @override
  Future<void> deleteAccount() async {
    final error = failure;
    if (error != null) {
      throw error;
    }

    deletedAccounts++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const masterPassword = 'correct horse battery staple';
  late FakeSyncServer server;
  late FakeAuthRepository authRepository;
  late ProviderContainer device;

  setUp(() async {
    server = FakeSyncServer();
    authRepository = FakeAuthRepository();
    device = createTestContainer(
      server: server,
      overrides: [authRepositoryProvider.overrideWithValue(authRepository)],
    );
    await logInAndEnableSync(device);
    await device
        .read(vaultUseCaseProvider)
        .createVault(masterPassword: masterPassword, security: fastSecurity);
    expect(
      await device.read(syncUseCaseProvider).synchronize(),
      SyncOutcome.created,
    );
  });

  AccountDeletionUseCase deletion() =>
      device.read(accountDeletionUseCaseProvider);

  test(
    'deletes the vaults of the server, then the account, and keeps the vault of the device',
    () async {
      await deletion().deleteAccount(masterPassword: masterPassword);

      final metadata = await device.read(syncRepositoryProvider).getMetadata();
      expect(server.vaults, isEmpty);
      expect(authRepository.deletedAccounts, 1);
      expect(metadata.remoteVaultId, isNull);
      expect(device.read(vaultSessionProvider).status, VaultStatus.unlocked);
    },
  );

  test(
    'deletes nothing when the master password of the open vault is wrong',
    () async {
      await expectLater(
        deletion().deleteAccount(masterPassword: 'wrong password'),
        throwsA(isA<InvalidMasterPasswordException>()),
      );

      expect(server.vaults, hasLength(1));
      expect(authRepository.deletedAccounts, 0);
    },
  );

  test(
    'keeps the account when the vaults of the server could not be deleted',
    () async {
      server.isOffline = true;

      await expectLater(
        deletion().deleteAccount(masterPassword: masterPassword),
        throwsA(isA<SyncOfflineException>()),
      );

      server.isOffline = false;
      expect(server.vaults, hasLength(1));
      expect(authRepository.deletedAccounts, 0);
    },
  );

  test(
    'a new attempt deletes the account left behind, the vaults being gone already',
    () async {
      authRepository.failure = const AccountDeletionException();
      await expectLater(
        deletion().deleteAccount(masterPassword: masterPassword),
        throwsA(isA<AccountDeletionException>()),
      );
      expect(server.vaults, isEmpty);

      authRepository.failure = null;
      await deletion().deleteAccount(masterPassword: masterPassword);

      expect(authRepository.deletedAccounts, 1);
    },
  );

  test('asks no master password when no vault is open on the device', () async {
    await device.read(vaultUseCaseProvider).lock();

    await deletion().deleteAccount();

    expect(server.vaults, isEmpty);
    expect(authRepository.deletedAccounts, 1);
  });
}
