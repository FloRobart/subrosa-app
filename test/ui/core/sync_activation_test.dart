import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/sync/sync_state.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/account/view_models/account_viewmodel.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';
import 'package:subrosa_app/ui/core/settings/sync_activation.dart';
import 'package:subrosa_app/ui/vault/view_models/sync_proposal_viewmodel.dart';

import '../../helpers/fake_sync_repository.dart';
import '../../helpers/test_container.dart';

/// The synchronisation is proposed once at the top of the vault, and turned on from that
/// proposal, from the account screen or when a vault comes from the account.
void main() {
  const masterPassword = 'correct horse battery staple';
  late FakeSyncServer server;
  late ProviderContainer device;

  setUp(() async {
    server = FakeSyncServer();
    device = createTestContainer(server: server);
    await device.read(appSettingsProvider.future);
    await device
        .read(vaultUseCaseProvider)
        .createVault(masterPassword: masterPassword, security: fastSecurity);
  });

  SyncActivation activation() => device.read(syncActivationProvider);
  bool showsProposal() => device.read(showSyncProposalProvider);
  Future<AppSettings> storedSettings() =>
      device.read(settingsRepositoryProvider).getAppSettings();

  /// Waits for the synchronisation started in the background, if any.
  Future<void> waitForSynchronisation(ProviderContainer container) {
    return container.read(syncUseCaseProvider).synchronize();
  }

  test('shows the proposal until the user says no, and never again', () async {
    expect(showsProposal(), isTrue);

    await activation().declineProposal();

    expect(showsProposal(), isFalse);
    expect((await storedSettings()).syncProposalAnswered, isTrue);
    expect((await storedSettings()).syncEnabled, isFalse);
  });

  test('never shows the proposal in the autofill window', () async {
    final autofillWindow = createTestContainer(
      overrides: [appModeProvider.overrideWithValue(AppMode.autofill)],
    );
    await autofillWindow.read(appSettingsProvider.future);

    expect(autofillWindow.read(showSyncProposalProvider), isFalse);
  });

  test(
    'asks to log in first, and keeps the proposal until the synchronisation is on',
    () async {
      expect(
        await activation().acceptProposal(),
        SyncProposalAnswer.needsLogin,
      );

      expect((await storedSettings()).syncEnabled, isFalse);
      expect(showsProposal(), isTrue);
    },
  );

  test(
    'turns the synchronisation on and sends the vault, even empty',
    () async {
      await logIn(device);

      expect(await activation().acceptProposal(), SyncProposalAnswer.enabled);
      await waitForSynchronisation(device);

      expect(server.vaults, hasLength(1));
      expect((await storedSettings()).syncEnabled, isTrue);
      expect((await storedSettings()).syncProposalAnswered, isTrue);
      expect(showsProposal(), isFalse);
    },
  );

  test('lets the user choose when the account already keeps a vault', () async {
    server.vaults['vault-of-another-device'] = StoredVault(
      id: 'vault-of-another-device',
      name: 'perso.kdbx',
      bytes: Uint8List(1),
      version: 1,
    );
    await logIn(device);

    expect(
      await activation().acceptProposal(),
      SyncProposalAnswer.needsVaultChoice,
    );

    expect((await storedSettings()).syncEnabled, isFalse);
    expect(
      server.vaults,
      hasLength(1),
      reason: 'no second vault on the server',
    );
  });

  test(
    'turning the synchronisation on from the account screen answers the proposal for good',
    () async {
      await logIn(device);
      await activation().setEnabled(true);
      await waitForSynchronisation(device);
      await activation().setEnabled(false);

      expect(showsProposal(), isFalse);
    },
  );

  test(
    'getting a vault from the account turns the synchronisation on',
    () async {
      final otherDevice = createTestContainer(server: server);
      await logInAndEnableSync(otherDevice);
      await otherDevice
          .read(vaultUseCaseProvider)
          .createVault(masterPassword: masterPassword, security: fastSecurity);
      await waitForSynchronisation(otherDevice);

      /* A new device, whose shared preferences start empty */
      final newDevice = createTestContainer(server: server);
      await newDevice.read(appSettingsProvider.future);
      await logIn(newDevice);
      final remote =
          (await newDevice.read(syncUseCaseProvider).listRemoteVaults()).single;
      await newDevice
          .read(accountViewModelProvider)
          .adoptRemoteVault(remote, masterPassword);
      await waitForSynchronisation(newDevice);

      final settings = await newDevice
          .read(settingsRepositoryProvider)
          .getAppSettings();
      expect(settings.syncEnabled, isTrue);
      expect(settings.syncProposalAnswered, isTrue);
    },
  );

  group('From a logout to the next login', () {
    setUp(() async {
      await logIn(device);
      await activation().setEnabled(true);
      await waitForSynchronisation(device);
    });

    SyncStatus shownStatus() => device.read(syncStateProvider).status;
    Future<void> endSession() =>
        device.read(authNotifierProvider.notifier).logout();

    test(
      'a logout asked by the user pauses the synchronisation without asking anything',
      () async {
        await endSession();
        await activation().pauseUntilNextLogin();

        expect(shownStatus(), SyncStatus.disabled);
        expect(
          (await storedSettings()).syncEnabled,
          isTrue,
          reason: 'it resumes at the next login',
        );
      },
    );

    test(
      'staying logged out once the session ended by itself stops asking to log in',
      () async {
        await endSession();
        await device.read(syncUseCaseProvider).refreshState();
        expect(shownStatus(), SyncStatus.needsLogin);

        await activation().pauseUntilNextLogin();

        expect(shownStatus(), SyncStatus.disabled);
      },
    );

    test(
      'the next login sends the changes made meanwhile, and a later expiry asks again',
      () async {
        await endSession();
        await activation().pauseUntilNextLogin();
        final root = device
            .read(entryUseCaseProvider)
            .getGroupContent(null)
            .group
            .uuid;
        await device
            .read(entryUseCaseProvider)
            .createEntry(
              EntryDraft(
                title: 'Saved while logged out',
                username: 'user',
                password: 'secret',
                url: '',
                notes: '',
                groupUuid: root,
              ),
            );
        expect(server.vaults.values.single.version, 1);

        await logIn(device);
        await activation().resumeAfterLogin();
        await waitForSynchronisation(device);

        expect(server.vaults.values.single.version, 2);
        expect(shownStatus(), SyncStatus.idle);
        expect((await storedSettings()).syncPausedByLogout, isFalse);

        await endSession();
        await device.read(syncUseCaseProvider).refreshState();
        expect(shownStatus(), SyncStatus.needsLogin);
      },
    );
  });

  test(
    'a change made before any screen read the settings keeps the other settings',
    () async {
      final freshDevice = createTestContainer(server: server);
      final repository = freshDevice.read(settingsRepositoryProvider);
      await repository.saveAppSettings(
        const AppSettings(lockAfterInactivitySeconds: 1234, syncEnabled: true),
      );

      await freshDevice.read(syncActivationProvider).resumeAfterLogin();
      await waitForSynchronisation(freshDevice);

      final settings = await repository.getAppSettings();
      expect(settings.lockAfterInactivitySeconds, 1234);
      expect(settings.syncEnabled, isTrue);
    },
  );
}
