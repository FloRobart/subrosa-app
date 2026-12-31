import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/group_content.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/group_usecase.dart';

import '../../helpers/two_devices.dart';

/// Synchronisation of a folder changed on one device while the other one adds an
/// account to it.
///
/// The new account must bring back neither the old name of the folder nor its old
/// place, whichever device synchronises first.
void main() {
  late TwoDevices devices;
  late ProviderContainer deviceA;
  late ProviderContainer deviceB;
  late String folderUuid;

  GroupUseCase folders(ProviderContainer device) =>
      device.read(groupUseCaseProvider);

  GroupContent folderOn(ProviderContainer device) =>
      device.read(entryUseCaseProvider).getGroupContent(folderUuid);

  List<String> accountsOn(ProviderContainer device) =>
      folderOn(device).entries.map((entry) => entry.title).toList();

  String? parentNameOn(ProviderContainer device) {
    final path = folderOn(device).breadcrumbs.map((folder) => folder.name);
    return path.elementAt(path.length - 2);
  }

  Future<void> addAccount(ProviderContainer device, String title) {
    final draft = EntryDraft(
      title: title,
      username: '',
      password: '',
      url: '',
      notes: '',
      groupUuid: folderUuid,
    );

    return devices.aMinuteLater(
      () => device.read(entryUseCaseProvider).createEntry(draft),
    );
  }

  /// Synchronises each device in turn, until both know everything.
  Future<void> synchronizeAll(List<ProviderContainer> order) async {
    for (final device in [...order, ...order]) {
      await devices.synchronize(device);
    }
  }

  setUp(() async {
    devices = TwoDevices();
    deviceA = devices.deviceA;
    deviceB = devices.deviceB;

    await devices.shareVault(
      fillVault: () async {
        final folder = await folders(
          deviceA,
        ).createGroup(parentUuid: null, name: 'Banque');
        folderUuid = folder.uuid;
        await addAccount(deviceA, 'Old account');
      },
    );
  });

  for (final isDeviceAFirst in [true, false]) {
    final description = isDeviceAFirst ? 'A' : 'B';
    List<ProviderContainer> order() =>
        isDeviceAFirst ? [deviceA, deviceB] : [deviceB, deviceA];

    test(
      'a folder renamed on A keeps its new name, $description first',
      () async {
        await devices.aMinuteLater(
          () => folders(deviceA).renameGroup(folderUuid, 'Finances'),
        );
        await addAccount(deviceB, 'New account');
        await synchronizeAll(order());

        for (final device in [deviceA, deviceB]) {
          expect(folderOn(device).group.name, 'Finances');
          expect(accountsOn(device), ['New account', 'Old account']);
        }
      },
    );

    test(
      'a folder deleted on A goes to the recycle bin of B with its new account, '
      '$description first',
      () async {
        await devices.aMinuteLater(
          () => folders(deviceA).deleteGroup(folderUuid),
        );
        await addAccount(deviceB, 'New account');
        await synchronizeAll(order());

        for (final device in [deviceA, deviceB]) {
          expect(parentNameOn(device), Constantes.recycleBinGroupName);
          expect(accountsOn(device), ['New account', 'Old account']);
        }
      },
    );
  }
}
