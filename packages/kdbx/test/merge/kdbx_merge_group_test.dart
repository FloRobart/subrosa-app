import 'package:kdbx/kdbx.dart';
import 'package:kdbx/src/kdbx_object.dart';
import 'package:test/test.dart';

import '../internal/shared_vault.dart';
import '../internal/test_utils.dart';

/// Merge of the groups between devices sharing the same vault.
///
/// KeePass keeps no history for a group, only two dates: the last change of its name,
/// notes, icon and settings, and its last move. Each of them is merged on its own, and
/// what the group holds changes neither.
void main() {
  const newName = 'Finances';

  final testUtil = TestUtil();
  final vault = SharedVault();

  late KdbxFile deviceA;
  late KdbxFile deviceB;
  late KdbxFile deviceC;
  late KdbxUuid folderUuid;

  KdbxGroup folderOn(KdbxFile device) => device.findGroupByUuid(folderUuid);

  Iterable<String?> accountsOn(KdbxFile device) => folderOn(device).entries.map(
    (entry) => entry.getString(KdbxKeyCommon.USER_NAME)?.getText(),
  );

  void addAccount(KdbxFile device) => testUtil.createEntry(
    device,
    folderOn(device),
    'new account',
    'password',
  );

  Future<void> rename(KdbxFile device, String name) =>
      vault.change(device, () => folderOn(device).name.set(name));

  /// Moves the folder to the recycle bin.
  Future<void> delete(KdbxFile device) =>
      vault.change(device, () => device.deleteGroup(folderOn(device)));

  /// What may happen to the folder without changing its name.
  final otherChanges = <String, void Function(KdbxFile device)>{
    'an entry is added to it': addAccount,
    'an entry is moved to it': (device) =>
        device.move(device.body.rootGroup.entries.single, folderOn(device)),
    'an entry is taken out of it': (device) =>
        device.move(folderOn(device).entries.single, device.body.rootGroup),
    'an entry of it is deleted for good': (device) =>
        device.deletePermanently(folderOn(device).entries.single),
    'a group is added to it': (device) =>
        device.createGroup(parent: folderOn(device), name: 'New group'),
    'a group of it is deleted for good': (device) =>
        device.deletePermanently(folderOn(device).groups.single),
    'it goes to the recycle bin': (device) =>
        device.deleteGroup(folderOn(device)),
  };

  /// Three devices with a folder, which holds an entry and a group.
  setUp(() async {
    vault.resetClock();

    await vault.withFakeClock(() async {
      final original = testUtil.createEmptyFile();
      final rootGroup = original.body.rootGroup;
      final folder = original.createGroup(parent: rootGroup, name: 'Banque');
      original.createGroup(parent: folder, name: 'Archives');
      testUtil.createEntry(original, folder, 'account', 'password');
      testUtil.createEntry(original, rootGroup, 'root account', 'password');

      folderUuid = folder.uuid;
      [deviceA, deviceB, deviceC] = await vault.shareWith(3, original);
    });
  });

  for (final MapEntry(key: event, value: applyChange) in otherChanges.entries) {
    test(
      'a group keeps its date when $event',
      () => vault.withFakeClock(() async {
        final folder = folderOn(deviceA);
        final modificationTime = folder.times.lastModificationTime.get();

        vault.proceedMinutes(1);
        applyChange(deviceA);

        expect(folder.times.lastModificationTime.get(), modificationTime);
        expect(folder.isDirty, isTrue);
      }),
    );
  }

  group('a group renamed on one device', () {
    for (final MapEntry(key: event, value: applyChange)
        in otherChanges.entries) {
      test(
        'keeps its new name when $event later on the other device',
        () => vault.withFakeClock(() async {
          await rename(deviceA, newName);
          await vault.change(deviceB, () => applyChange(deviceB));
          await vault.receive(deviceB, from: deviceA);
          await vault.receive(deviceA, from: deviceB);

          expect(folderOn(deviceA).name.get(), newName);
          expect(folderOn(deviceB).name.get(), newName);
        }),
      );
    }

    test(
      'keeps its new name when the other device receives an entry of a third one',
      () => vault.withFakeClock(() async {
        await vault.change(deviceC, () => addAccount(deviceC));
        await rename(deviceA, newName);
        await vault.receive(deviceB, from: deviceC);
        await vault.receive(deviceB, from: deviceA);
        await vault.receive(deviceA, from: deviceB);

        for (final device in [deviceA, deviceB]) {
          expect(folderOn(device).name.get(), newName);
          expect(accountsOn(device), ['account', 'new account']);
        }
      }),
    );

    test(
      'takes the last name when the other device renames it too',
      () => vault.withFakeClock(() async {
        await rename(deviceA, 'first name');
        await rename(deviceB, 'last name');
        await vault.receive(deviceA, from: deviceB);
        await vault.receive(deviceB, from: deviceA);

        expect(folderOn(deviceA).name.get(), 'last name');
        expect(folderOn(deviceB).name.get(), 'last name');
      }),
    );
  });

  group('a group moved to the recycle bin of one device', () {
    test(
      'goes there on every device, with the entry added meanwhile on another one',
      () => vault.withFakeClock(() async {
        await delete(deviceA);
        await vault.change(deviceB, () => addAccount(deviceB));

        /* B sends its vault first, where the folder is still in its place */
        await vault.receive(deviceC, from: deviceB);
        await vault.receive(deviceA, from: deviceB);
        await vault.receive(deviceB, from: deviceA);
        await vault.receive(deviceC, from: deviceA);

        for (final device in [deviceA, deviceB, deviceC]) {
          expect(folderOn(device).isInRecycleBin(), isTrue);
          expect(accountsOn(device), ['account', 'new account']);
        }
      }),
    );

    test(
      'goes there on every device when another one renamed it later',
      () => vault.withFakeClock(() async {
        await delete(deviceA);
        await rename(deviceB, newName);
        await vault.receive(deviceA, from: deviceB);
        await vault.receive(deviceB, from: deviceA);

        for (final device in [deviceA, deviceB]) {
          expect(folderOn(device).isInRecycleBin(), isTrue);
          expect(folderOn(device).name.get(), newName);
        }
      }),
    );

    test(
      'comes back on every device when it is restored later on another one',
      () => vault.withFakeClock(() async {
        await delete(deviceA);
        await vault.receive(deviceB, from: deviceA);
        await vault.change(
          deviceB,
          () => deviceB.move(folderOn(deviceB), deviceB.body.rootGroup),
        );
        await rename(deviceA, newName);
        await vault.receive(deviceA, from: deviceB);
        await vault.receive(deviceB, from: deviceA);

        for (final device in [deviceA, deviceB]) {
          expect(folderOn(device).parent, device.body.rootGroup);
          expect(folderOn(device).name.get(), newName);
        }
      }),
    );

    test(
      'comes back with the entry added on another device when the recycle bin was '
      'emptied before this entry arrived',
      () => vault.withFakeClock(() async {
        await delete(deviceA);
        await vault.change(deviceB, () => addAccount(deviceB));
        await vault.change(
          deviceA,
          () => deviceA.deletePermanently(folderOn(deviceA)),
        );
        await vault.receive(deviceA, from: deviceB);
        await vault.receive(deviceB, from: deviceA);

        for (final device in [deviceA, deviceB]) {
          expect(folderOn(device).isInRecycleBin(), isFalse);
          expect(accountsOn(device), ['new account']);
        }
      }),
    );

    test(
      'leaves it when it is still in place on another device with the same date',
      () => vault.withFakeClock(() async {
        /* Until patch 19, A then took the date of the place that the folder has on B */
        final lastMove = folderOn(deviceA).times.locationChanged.get();
        await delete(deviceA);
        folderOn(deviceA).times.locationChanged.set(lastMove);

        await vault.change(deviceB, () => addAccount(deviceB));
        await vault.receive(deviceB, from: deviceA);
        await vault.receive(deviceA, from: deviceB);

        for (final device in [deviceA, deviceB]) {
          expect(folderOn(device).isInRecycleBin(), isFalse);
          expect(accountsOn(device), ['account', 'new account']);
        }
      }),
    );

    test(
      'disappears from every device once deleted for good, even when another one '
      'moved it to its recycle bin later',
      () => vault.withFakeClock(() async {
        await delete(deviceA);
        await vault.change(
          deviceA,
          () => deviceA.deletePermanently(folderOn(deviceA)),
        );
        await delete(deviceB);
        await vault.receive(deviceA, from: deviceB);
        await vault.receive(deviceB, from: deviceA);

        for (final device in [deviceA, deviceB]) {
          final groups = device.body.rootGroup.getAllGroups();
          expect(groups.findByUuid(folderUuid), isNull);
        }
      }),
    );
  });

  test(
    'two groups moved into each other on two devices find the same place as soon as one '
    'of them leaves the other one',
    () => vault.withFakeClock(() async {
      late KdbxUuid otherFolderUuid;
      KdbxGroup otherFolderOn(KdbxFile device) =>
          device.findGroupByUuid(otherFolderUuid);

      await vault.change(deviceA, () {
        final rootGroup = deviceA.body.rootGroup;
        final folder = deviceA.createGroup(parent: rootGroup, name: 'Voyages');
        otherFolderUuid = folder.uuid;
      });
      await vault.receive(deviceB, from: deviceA);

      await vault.change(
        deviceB,
        () => deviceB.move(folderOn(deviceB), otherFolderOn(deviceB)),
      );
      await vault.change(
        deviceA,
        () => deviceA.move(otherFolderOn(deviceA), folderOn(deviceA)),
      );
      await vault.receive(deviceA, from: deviceB);
      await vault.receive(deviceB, from: deviceA);

      await vault.change(
        deviceA,
        () => deviceA.move(otherFolderOn(deviceA), deviceA.body.rootGroup),
      );
      await vault.receive(deviceB, from: deviceA);
      await vault.receive(deviceA, from: deviceB);

      for (final device in [deviceA, deviceB]) {
        expect(folderOn(device).parent, otherFolderOn(device));
        expect(otherFolderOn(device).parent, device.body.rootGroup);
      }
    }),
  );
}
