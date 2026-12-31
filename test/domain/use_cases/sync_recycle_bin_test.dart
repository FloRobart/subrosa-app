import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/group_usecase.dart';

import '../../helpers/two_devices.dart';

/// Synchronisation of accounts deleted on two devices which each have their own recycle
/// bin.
///
/// The vault must keep only one recycle bin with every deleted account: they would
/// otherwise be back among the other accounts.
void main() {
  late TwoDevices devices;
  late ProviderContainer deviceA;
  late ProviderContainer deviceB;
  late Map<String, String> uuidsByTitle;

  EntryUseCase accounts(ProviderContainer device) =>
      device.read(entryUseCaseProvider);

  List<String> titlesOf(List<EntrySummary> entries) =>
      entries.map((entry) => entry.title).toList();

  Future<void> createAccount(String title) async {
    final account = await accounts(deviceA).createEntry(
      EntryDraft(
        title: title,
        username: '',
        password: '',
        url: '',
        notes: '',
        groupUuid: accounts(deviceA).getGroupContent(null).group.uuid,
      ),
    );
    uuidsByTitle[title] = account.uuid;
  }

  Future<void> deleteAccount(ProviderContainer device, String title) => devices
      .aMinuteLater(() => accounts(device).deleteEntry(uuidsByTitle[title]!));

  /// Deletes the recycle bin for good, with everything it holds.
  Future<void> deleteRecycleBin(ProviderContainer device) {
    final recycleBin = accounts(device).getGroupContent(null).groups.single;

    return devices.aMinuteLater(
      () => device.read(groupUseCaseProvider).deleteGroup(recycleBin.uuid),
    );
  }

  /// Synchronises each device in turn, until both know everything.
  Future<void> synchronizeAll(List<ProviderContainer> order) async {
    for (final device in [...order, ...order]) {
      await devices.synchronize(device);
    }
  }

  void expectOnlyOneRecycleBin({
    required List<String> deletedAccounts,
    required List<String> otherAccounts,
  }) {
    for (final device in [deviceA, deviceB]) {
      final folder = accounts(device).getGroupContent(null).groups.single;
      expect(folder.isRecycleBin, isTrue);
      expect(folder.name, Constantes.recycleBinGroupName);

      final content = accounts(device).getGroupContent(folder.uuid);
      expect(titlesOf(content.entries), deletedAccounts);
      expect(titlesOf(accounts(device).getAllEntries()), otherAccounts);
    }
  }

  setUp(() async {
    uuidsByTitle = {};
    devices = TwoDevices();
    deviceA = devices.deviceA;
    deviceB = devices.deviceB;

    await devices.shareVault(
      fillVault: () async {
        await createAccount('Bank');
        await createAccount('Forum');
        await createAccount('Mail');
      },
    );
  });

  for (final isDeviceAFirst in [true, false]) {
    final description = isDeviceAFirst ? 'A' : 'B';
    List<ProviderContainer> order() =>
        isDeviceAFirst ? [deviceA, deviceB] : [deviceB, deviceA];

    test(
      'the first accounts deleted on each device are in the same recycle bin, '
      '$description first',
      () async {
        await deleteAccount(deviceA, 'Bank');
        await deleteAccount(deviceB, 'Forum');
        await synchronizeAll(order());

        expectOnlyOneRecycleBin(
          deletedAccounts: ['Bank', 'Forum'],
          otherAccounts: ['Mail'],
        );
      },
    );

    test(
      'an account deleted on B stays in the recycle bin that A deletes for good '
      'meanwhile, $description first',
      () async {
        await deleteAccount(deviceA, 'Bank');
        await synchronizeAll([deviceA, deviceB]);

        await deleteAccount(deviceB, 'Forum');
        await deleteRecycleBin(deviceA);
        await synchronizeAll(order());

        expectOnlyOneRecycleBin(
          deletedAccounts: ['Forum'],
          otherAccounts: ['Mail'],
        );
      },
    );
  }
}
