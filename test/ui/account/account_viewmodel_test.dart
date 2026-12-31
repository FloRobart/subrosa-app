import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/models/auth/auth_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/use_cases/auth/account_deletion/account_deletion_usecase.dart';
import 'package:subrosa_app/domain/use_cases/auth/login/login_usecase.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/account/view_models/account_viewmodel.dart';

import '../../helpers/recording_sync_activation.dart';

/// Logs out while the FlorAccess server cannot be reached: the device is logged out
/// anyway, then the error reaches the screen.
class UnreachableServerLoginUseCase implements LoginUseCase {
  @override
  Future<void> logout() async {
    throw Exception('FlorAccess unreachable');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Deletes the account, or fails with [failure] when it is set.
class RecordingAccountDeletionUseCase implements AccountDeletionUseCase {
  RecordingAccountDeletionUseCase({this.failure});

  final Exception? failure;
  final List<String?> masterPasswords = [];

  @override
  Future<void> deleteAccount({String? masterPassword}) async {
    masterPasswords.add(masterPassword);
    final error = failure;
    if (error != null) {
      throw error;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Deletes a vault of the server, linked to the open vault or not.
class DeletingSyncUseCase implements SyncUseCase {
  DeletingSyncUseCase({required this.linkedVaultId});

  final String linkedVaultId;

  @override
  Future<bool> deleteRemoteVault(String id) async => id == linkedVaultId;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Gets a vault of the server on the device, or fails with [failure] once it is
/// downloaded when it is set.
class AdoptingSyncUseCase implements SyncUseCase {
  AdoptingSyncUseCase({this.failure});

  final Exception? failure;

  @override
  Future<RemoteVaultAdoption> adoptRemoteVault(
    RemoteVault remote,
    String masterPassword, {
    void Function(RemoteVaultAdoptionStep step)? onStep,
  }) async {
    onStep?.call(RemoteVaultAdoptionStep.downloading);
    final error = failure;
    if (error != null) {
      throw error;
    }

    onStep?.call(RemoteVaultAdoptionStep.saving);
    return RemoteVaultAdoption.downloaded;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The logout does not synchronise anything.
class UnusedSyncUseCase implements SyncUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// These actions of the account screen never touch the vault itself.
class UnusedVaultUseCase implements VaultUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

RemoteVault remoteVault(String id) {
  return RemoteVault(
    id: id,
    name: 'subrosa_keepass.kdbx',
    sizeBytes: 1,
    contentSha256: '',
    version: 1,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
}

void main() {
  test(
    'a logout pauses the synchronisation, even when the server could not be told',
    () async {
      final activation = RecordingSyncActivation();
      final viewModel = AccountViewModel(
        loginUseCase: UnreachableServerLoginUseCase(),
        accountDeletionUseCase: RecordingAccountDeletionUseCase(),
        syncUseCase: UnusedSyncUseCase(),
        vaultUseCase: UnusedVaultUseCase(),
        syncActivation: activation,
      );

      await expectLater(viewModel.logout(), throwsException);

      expect(activation.calls, ['pauseUntilNextLogin']);
    },
  );

  group('Deletion of the account', () {
    test('turns the synchronisation off once the account is deleted', () async {
      final activation = RecordingSyncActivation();
      final deletion = RecordingAccountDeletionUseCase();
      final viewModel = AccountViewModel(
        loginUseCase: UnreachableServerLoginUseCase(),
        accountDeletionUseCase: deletion,
        syncUseCase: UnusedSyncUseCase(),
        vaultUseCase: UnusedVaultUseCase(),
        syncActivation: activation,
      );

      await viewModel.deleteAccount(masterPassword: 'master password');

      expect(deletion.masterPasswords, ['master password']);
      expect(activation.calls, ['setEnabled(false)']);
    });

    test('changes nothing when the account could not be deleted', () async {
      final activation = RecordingSyncActivation();
      final viewModel = AccountViewModel(
        loginUseCase: UnreachableServerLoginUseCase(),
        accountDeletionUseCase: RecordingAccountDeletionUseCase(
          failure: const AccountDeletionException(),
        ),
        syncUseCase: UnusedSyncUseCase(),
        vaultUseCase: UnusedVaultUseCase(),
        syncActivation: activation,
      );

      await expectLater(
        viewModel.deleteAccount(),
        throwsA(isA<AccountDeletionException>()),
      );

      expect(activation.calls, isEmpty);
    });
  });

  group('Getting a vault of the server', () {
    AccountViewModel createViewModel(
      SyncUseCase syncUseCase,
      RecordingSyncActivation activation,
    ) {
      return AccountViewModel(
        loginUseCase: UnreachableServerLoginUseCase(),
        accountDeletionUseCase: RecordingAccountDeletionUseCase(),
        syncUseCase: syncUseCase,
        vaultUseCase: UnusedVaultUseCase(),
        syncActivation: activation,
      );
    }

    test('tells its steps, then turns the synchronisation on', () async {
      final activation = RecordingSyncActivation();
      final viewModel = createViewModel(AdoptingSyncUseCase(), activation);
      final steps = <RemoteVaultAdoptionStep>[];

      await viewModel.adoptRemoteVault(
        remoteVault('vault-1'),
        'master password',
        onStep: steps.add,
      );

      expect(steps, [
        RemoteVaultAdoptionStep.downloading,
        RemoteVaultAdoptionStep.saving,
      ]);
      expect(activation.calls, ['setEnabled(true)']);
    });

    test('leaves the synchronisation as it is when it fails', () async {
      final activation = RecordingSyncActivation();
      final viewModel = createViewModel(
        AdoptingSyncUseCase(failure: const InvalidMasterPasswordException()),
        activation,
      );

      await expectLater(
        viewModel.adoptRemoteVault(remoteVault('vault-1'), 'wrong password'),
        throwsA(isA<InvalidMasterPasswordException>()),
      );

      expect(activation.calls, isEmpty);
    });
  });

  group('Deletion of a vault of the server', () {
    test(
      'turns the synchronisation off when it is the vault of this device',
      () async {
        final activation = RecordingSyncActivation();
        final viewModel = AccountViewModel(
          loginUseCase: UnreachableServerLoginUseCase(),
          accountDeletionUseCase: RecordingAccountDeletionUseCase(),
          syncUseCase: DeletingSyncUseCase(linkedVaultId: 'vault-1'),
          vaultUseCase: UnusedVaultUseCase(),
          syncActivation: activation,
        );

        expect(
          await viewModel.deleteRemoteVault(remoteVault('vault-1')),
          isTrue,
        );
        expect(activation.calls, ['setEnabled(false)']);
      },
    );

    test(
      'keeps the synchronisation for another vault of the account',
      () async {
        final activation = RecordingSyncActivation();
        final viewModel = AccountViewModel(
          loginUseCase: UnreachableServerLoginUseCase(),
          accountDeletionUseCase: RecordingAccountDeletionUseCase(),
          syncUseCase: DeletingSyncUseCase(linkedVaultId: 'vault-1'),
          vaultUseCase: UnusedVaultUseCase(),
          syncActivation: activation,
        );

        expect(
          await viewModel.deleteRemoteVault(remoteVault('vault-2')),
          isFalse,
        );
        expect(activation.calls, isEmpty);
      },
    );
  });
}
