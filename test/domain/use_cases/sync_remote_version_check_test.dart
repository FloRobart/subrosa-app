import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/sync/remote_version_check_notifier.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/sync/remote_version_check.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

import '../../helpers/fake_sync_repository.dart';
import '../../helpers/fake_vault_file_repository.dart';
import '../../helpers/test_container.dart';

/// A device keeps up with the others without waiting for a change of its own: the
/// server is asked while the vault is locked, and a device that only received changes
/// does not send them back.
void main() {
  const masterPassword = 'correct horse battery staple';
  late FakeSyncServer server;
  late ProviderContainer deviceA;
  late ProviderContainer deviceB;

  setUp(() async {
    server = FakeSyncServer();
    deviceA = createTestContainer(server: server);
    deviceB = createTestContainer(server: server);
    await logInAndEnableSync(deviceA);
    await logInAndEnableSync(deviceB);
  });

  EntryUseCase entries(ProviderContainer device) =>
      device.read(entryUseCaseProvider);
  SyncUseCase sync(ProviderContainer device) =>
      device.read(syncUseCaseProvider);
  VaultUseCase vault(ProviderContainer device) =>
      device.read(vaultUseCaseProvider);
  RemoteVersionCheck shownCheck(ProviderContainer device) =>
      device.read(remoteVersionCheckProvider);

  List<String> titles(ProviderContainer device) {
    return entries(device).getAllEntries().map((entry) => entry.title).toList();
  }

  /// Runs [action] at [offset] from now, so that the modification dates are ordered.
  Future<T> at<T>(Duration offset, Future<T> Function() action) {
    final instant = DateTime.now().toUtc().add(offset);
    return withClock(Clock.fixed(instant), action);
  }

  EntryDraft draft(String groupUuid, String title) {
    return EntryDraft(
      title: title,
      username: 'user',
      password: 'password of $title',
      url: 'https://site.example.com',
      notes: '',
      groupUuid: groupUuid,
    );
  }

  /// Device A creates the vault with one account and sends it, device B downloads it.
  /// Returns the uuid of the root folder.
  Future<String> shareVault() async {
    await vault(
      deviceA,
    ).createVault(masterPassword: masterPassword, security: fastSecurity);
    final root = entries(deviceA).getGroupContent(null).group.uuid;
    await at(
      const Duration(hours: 1),
      () => entries(deviceA).createEntry(draft(root, 'Site')),
    );
    expect(await sync(deviceA).synchronize(), SyncOutcome.created);

    final remote = (await sync(deviceB).listRemoteVaults()).single;
    await sync(deviceB).adoptRemoteVault(remote, masterPassword);

    return root;
  }

  /// Device B adds an account and sends its vault.
  Future<void> sendAccountFromB(
    String root,
    String title,
    Duration offset,
  ) async {
    await at(offset, () => entries(deviceB).createEntry(draft(root, title)));
    expect(await sync(deviceB).synchronize(), SyncOutcome.uploaded);
  }

  group('A device that only receives changes', () {
    test(
      'does not send them back, so that every device finds the server up to date',
      () async {
        final root = await shareVault();
        await sendAccountFromB(root, 'From B', const Duration(hours: 2));
        expect(server.vaults.values.single.version, 2);

        expect(await sync(deviceA).synchronize(), SyncOutcome.downloaded);
        expect(titles(deviceA), containsAll(['Site', 'From B']));
        expect(
          server.vaults.values.single.version,
          2,
          reason: 'nothing new to send back',
        );

        expect(await sync(deviceB).synchronize(), SyncOutcome.upToDate);
        expect(await sync(deviceA).synchronize(), SyncOutcome.upToDate);
      },
    );

    test('sends what another writer of the file saved during the merge', () async {
      final root = await shareVault();

      /* Device C opened the same vault: its file plays the part of the file saved by
         the autofill window of A, behind the back of the session of A */
      final deviceC = createTestContainer(server: server);
      await logInAndEnableSync(deviceC);
      await sync(deviceC).adoptRemoteVault(
        (await sync(deviceC).listRemoteVaults()).single,
        masterPassword,
      );
      await at(const Duration(hours: 2), () {
        return entries(
          deviceC,
        ).createEntry(draft(root, 'Saved by the autofill window'));
      });
      sync(deviceC).cancelScheduledSynchronisation();
      final filesOfA =
          deviceA.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;
      final filesOfC =
          deviceC.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;
      filesOfA.files[deviceA.read(vaultSessionProvider).file!.path] =
          await filesOfC.readBytes(deviceC.read(vaultSessionProvider).file!);

      /* A only has to download the account of B, but its write merges the one of the window */
      await sendAccountFromB(root, 'From B', const Duration(hours: 3));
      expect(await sync(deviceA).synchronize(), SyncOutcome.downloaded);
      expect(
        titles(deviceA),
        containsAll(['Site', 'From B', 'Saved by the autofill window']),
      );

      final metadata = await deviceA.read(syncRepositoryProvider).getMetadata();
      expect(
        metadata.hasLocalChanges,
        isTrue,
        reason: 'the account of the window is not on the server',
      );
      expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);

      expect(await sync(deviceB).synchronize(), SyncOutcome.downloaded);
      expect(titles(deviceB), contains('Saved by the autofill window'));
    });
  });

  group('Check before the unlock', () {
    test(
      'says the vault is up to date when no other device sent a version',
      () async {
        await shareVault();
        await vault(deviceA).lock();
        final downloadsBefore = server.downloads;

        expect(
          await sync(deviceA).checkRemoteVersion(),
          RemoteVersionCheck.upToDate,
        );
        expect(shownCheck(deviceA), RemoteVersionCheck.upToDate);
        expect(
          server.downloads,
          downloadsBefore,
          reason: 'only the version is asked',
        );
      },
    );

    test(
      'downloads a newer version while locked, merged at the unlock without a second download',
      () async {
        final root = await shareVault();
        await vault(deviceA).lock();
        await sendAccountFromB(root, 'From B', const Duration(hours: 2));
        final downloadsBefore = server.downloads;

        expect(
          await sync(deviceA).checkRemoteVersion(),
          RemoteVersionCheck.newerVersionDownloaded,
        );
        expect(shownCheck(deviceA), RemoteVersionCheck.newerVersionDownloaded);
        expect(server.downloads, downloadsBefore + 1);

        await vault(deviceA).unlock(masterPassword);
        expect(await sync(deviceA).synchronize(), SyncOutcome.downloaded);
        expect(titles(deviceA), containsAll(['Site', 'From B']));
        expect(
          server.downloads,
          downloadsBefore + 1,
          reason: 'the version downloaded before the unlock served',
        );
      },
    );

    test(
      'downloads again a version sent between the check and the unlock',
      () async {
        final root = await shareVault();
        await vault(deviceA).lock();
        await sendAccountFromB(root, 'First from B', const Duration(hours: 2));
        expect(
          await sync(deviceA).checkRemoteVersion(),
          RemoteVersionCheck.newerVersionDownloaded,
        );
        await sendAccountFromB(root, 'Second from B', const Duration(hours: 3));
        final downloadsBefore = server.downloads;

        await vault(deviceA).unlock(masterPassword);
        expect(await sync(deviceA).synchronize(), SyncOutcome.downloaded);
        expect(titles(deviceA), containsAll(['First from B', 'Second from B']));
        expect(server.downloads, downloadsBefore + 1);
      },
    );

    test(
      'a synchronisation waits for the check still downloading instead of downloading twice',
      () async {
        final root = await shareVault();
        await vault(deviceA).lock();
        await sendAccountFromB(root, 'From B', const Duration(hours: 2));
        final downloadsBefore = server.downloads;

        /* The download of the check is held on the network while the user unlocks */
        server.downloadGate = Completer<void>();
        final check = sync(deviceA).checkRemoteVersion();
        await pumpEventQueue();
        expect(shownCheck(deviceA), RemoteVersionCheck.checking);

        await vault(deviceA).unlock(masterPassword);
        final synchronisation = sync(deviceA).synchronize();
        await pumpEventQueue();
        server.downloadGate!.complete();
        server.downloadGate = null;

        expect(await check, RemoteVersionCheck.newerVersionDownloaded);
        expect(await synchronisation, SyncOutcome.downloaded);
        expect(server.downloads, downloadsBefore + 1);
        expect(titles(deviceA), contains('From B'));
      },
    );

    test(
      'asks nothing while logged out, nor for a vault never sent to the server',
      () async {
        final loggedOutDevice = createTestContainer(server: server);
        await vault(
          loggedOutDevice,
        ).createVault(masterPassword: masterPassword, security: fastSecurity);
        await vault(loggedOutDevice).lock();

        /* The new container reset the shared preferences: A turns the synchronisation on again */
        await logInAndEnableSync(deviceA);
        await vault(
          deviceA,
        ).createVault(masterPassword: masterPassword, security: fastSecurity);
        await vault(deviceA).lock();

        expect(
          await sync(loggedOutDevice).checkRemoteVersion(),
          RemoteVersionCheck.notChecked,
        );
        expect(
          await sync(deviceA).checkRemoteVersion(),
          RemoteVersionCheck.notChecked,
        );
        expect(shownCheck(deviceA), RemoteVersionCheck.notChecked);
        expect(server.versionRequests, 0);
      },
    );

    test(
      'tells when the server cannot be reached, and the vault still unlocks',
      () async {
        await shareVault();
        await vault(deviceA).lock();
        server.isOffline = true;

        expect(
          await sync(deviceA).checkRemoteVersion(),
          RemoteVersionCheck.failed,
        );
        expect(shownCheck(deviceA), RemoteVersionCheck.failed);

        await vault(deviceA).unlock(masterPassword);
        expect(deviceA.read(vaultSessionProvider).status, VaultStatus.unlocked);
        server.isOffline = false;
      },
    );

    test(
      'says nothing of a version going back, left to the synchronisation which refuses it',
      () async {
        final root = await shareVault();
        await sendAccountFromB(root, 'From B', const Duration(hours: 2));
        expect(await sync(deviceA).synchronize(), SyncOutcome.downloaded);
        await vault(deviceA).lock();

        /* The server is restored from an old backup */
        server.vaults.values.single.version = 1;

        expect(
          await sync(deviceA).checkRemoteVersion(),
          RemoteVersionCheck.notChecked,
        );
        expect(shownCheck(deviceA), RemoteVersionCheck.notChecked);
      },
    );

    test(
      'downloads the bytes a restored server gave the version of this device, instead of saying it is up to date',
      () async {
        final root = await shareVault();
        final backup = server.backUp();
        await at(
          const Duration(hours: 2),
          () => entries(deviceA).createEntry(draft(root, 'Lost by the server')),
        );
        expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);
        await vault(deviceA).lock();

        /* The server is restored from the backup, then B sends its own version 2 */
        server.restore(backup);
        await sendAccountFromB(root, 'From B', const Duration(hours: 3));
        final downloadsBefore = server.downloads;

        expect(
          await sync(deviceA).checkRemoteVersion(),
          RemoteVersionCheck.newerVersionDownloaded,
        );
        expect(server.downloads, downloadsBefore + 1);

        await vault(deviceA).unlock(masterPassword);
        expect(await sync(deviceA).synchronize(), SyncOutcome.merged);
        expect(
          titles(deviceA),
          containsAll(['Site', 'Lost by the server', 'From B']),
        );
        expect(
          server.downloads,
          downloadsBefore + 1,
          reason: 'the bytes downloaded before the unlock served',
        );
      },
    );

    test(
      'forgets what the check found once the device uses another file',
      () async {
        final root = await shareVault();
        await vault(deviceA).lock();
        await sendAccountFromB(root, 'From B', const Duration(hours: 2));
        expect(
          await sync(deviceA).checkRemoteVersion(),
          RemoteVersionCheck.newerVersionDownloaded,
        );

        await vault(deviceA).forgetVault();

        expect(shownCheck(deviceA), RemoteVersionCheck.notChecked);
      },
    );
  });
}
