import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

import '../../helpers/fake_sync_repository.dart';
import '../../helpers/test_container.dart';

/// Synchronisation of permanent deletions between two devices.
///
/// Deleting an account twice (recycle bin, then for good) records a deletion
/// in the KeePass file. The merge must honour it: the account must not come
/// back from a device which still has it, unless that device modified the
/// account after the deletion.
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

  /// Runs [action] at [offset] from now, so that the modification dates are ordered.
  Future<T> at<T>(Duration offset, Future<T> Function() action) {
    final instant = DateTime.now().toUtc().add(offset);
    return withClock(Clock.fixed(instant), action);
  }

  EntryDraft draft(
    String groupUuid, {
    String title = 'Site',
    String password = 'initial',
  }) {
    return EntryDraft(
      title: title,
      username: 'user',
      password: password,
      url: 'https://site.example.com',
      notes: '',
      groupUuid: groupUuid,
    );
  }

  /// Device A creates the vault with one account and shares it with device B.
  /// Returns the uuid of the root folder and of the account.
  Future<({String root, String site})> shareVaultWithOneAccount() async {
    await deviceA
        .read(vaultUseCaseProvider)
        .createVault(masterPassword: masterPassword, security: fastSecurity);
    final root = entries(deviceA).getGroupContent(null).group.uuid;
    final site = await at(
      const Duration(hours: 1),
      () => entries(deviceA).createEntry(draft(root)),
    );
    expect(await sync(deviceA).synchronize(), SyncOutcome.created);

    final remote = (await sync(deviceB).listRemoteVaults()).single;
    await sync(deviceB).adoptRemoteVault(remote, masterPassword);
    expect(entries(deviceB).getEntryDetails(site.uuid), isNotNull);

    return (root: root, site: site.uuid);
  }

  /// Moves the account to the recycle bin, then deletes it for good.
  Future<void> deletePermanently(ProviderContainer device, String uuid) async {
    await entries(device).deleteEntry(uuid);
    await entries(device).deleteEntry(uuid);
  }

  test('an account deleted for good on A does not come back from B', () async {
    final vault = await shareVaultWithOneAccount();

    /* A deletes the account for good and sends the vault: version 2 */
    await at(
      const Duration(hours: 2),
      () => deletePermanently(deviceA, vault.site),
    );
    expect(entries(deviceA).getEntryDetails(vault.site), isNull);
    expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);
    expect(server.vaults.values.single.version, 2);

    /* B still has the account untouched: its synchronisation deletes it */
    expect(await sync(deviceB).synchronize(), SyncOutcome.downloaded);
    expect(entries(deviceB).getEntryDetails(vault.site), isNull);

    /* B adds another account and sends its vault: A receives it, the account stays deleted */
    await at(const Duration(hours: 3), () {
      return entries(
        deviceB,
      ).createEntry(draft(vault.root, title: 'Other', password: 'other'));
    });
    expect(await sync(deviceB).synchronize(), SyncOutcome.uploaded);
    expect(await sync(deviceA).synchronize(), SyncOutcome.downloaded);
    expect(entries(deviceA).getEntryDetails(vault.site), isNull);
    expect(entries(deviceA).getAllEntries().map((entry) => entry.title), [
      'Other',
    ]);

    /* Nothing is left to exchange, and the account is gone everywhere */
    expect(await sync(deviceB).synchronize(), SyncOutcome.upToDate);
    expect(await sync(deviceA).synchronize(), SyncOutcome.upToDate);
    expect(entries(deviceB).getEntryDetails(vault.site), isNull);
  });

  test(
    'an account deleted for good on A stays deleted when B sends its vault first',
    () async {
      final vault = await shareVaultWithOneAccount();

      /* B adds another account and sends the vault first: version 2 */
      await at(const Duration(hours: 2), () {
        return entries(
          deviceB,
        ).createEntry(draft(vault.root, title: 'Other', password: 'other'));
      });
      expect(await sync(deviceB).synchronize(), SyncOutcome.uploaded);

      /* A deletes the account for good, then merges B's vault which still has it */
      await at(
        const Duration(hours: 3),
        () => deletePermanently(deviceA, vault.site),
      );
      expect(await sync(deviceA).synchronize(), SyncOutcome.merged);
      expect(entries(deviceA).getEntryDetails(vault.site), isNull);
      expect(entries(deviceA).getAllEntries().map((entry) => entry.title), [
        'Other',
      ]);

      /* B receives the deletion */
      expect(await sync(deviceB).synchronize(), SyncOutcome.downloaded);
      expect(entries(deviceB).getEntryDetails(vault.site), isNull);
      expect(entries(deviceB).getAllEntries().map((entry) => entry.title), [
        'Other',
      ]);
    },
  );

  test(
    'an account modified on B after its deletion on A comes back on both devices',
    () async {
      final vault = await shareVaultWithOneAccount();

      /* A deletes the account for good and sends the vault */
      await at(
        const Duration(hours: 2),
        () => deletePermanently(deviceA, vault.site),
      );
      expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);

      /* B changes the password later, without knowing: the change wins over the deletion */
      await at(const Duration(hours: 3), () {
        return entries(
          deviceB,
        ).updateEntry(vault.site, draft(vault.root, password: 'changed on B'));
      });
      expect(await sync(deviceB).synchronize(), SyncOutcome.merged);
      expect(
        entries(deviceB).getEntryDetails(vault.site)!.password,
        'changed on B',
      );

      expect(await sync(deviceA).synchronize(), SyncOutcome.downloaded);
      expect(
        entries(deviceA).getEntryDetails(vault.site)!.password,
        'changed on B',
      );
    },
  );
}
