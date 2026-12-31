import 'package:kdbx/kdbx.dart';
import 'package:test/test.dart';

import '../internal/shared_vault.dart';
import '../internal/test_utils.dart';

/// Merge of the recycle bins between devices sharing the same vault.
///
/// A file only gets its recycle bin at its first deletion, and gets a new one after the
/// previous one was deleted for good: two devices may each have their own. Only one must
/// remain, with what was deleted on every device: the other one would become an ordinary
/// group, and the deleted entries would be back among the others.
void main() {
  final testUtil = TestUtil();
  final vault = SharedVault();

  late KdbxFile deviceA;
  late KdbxFile deviceB;
  late KdbxFile deviceC;

  String userNameOf(KdbxEntry entry) =>
      entry.getString(KdbxKeyCommon.USER_NAME)!.getText()!;

  KdbxEntry accountOn(KdbxFile device, String userName) =>
      device.body.rootGroup.getAllEntries().singleWhere(
        (entry) => userNameOf(entry) == userName,
      );

  /// Moves an account to the recycle bin.
  Future<void> delete(KdbxFile device, String userName) => vault.change(
    device,
    () => device.deleteEntry(accountOn(device, userName)),
  );

  Future<void> restore(KdbxFile device, String userName) => vault.change(
    device,
    () => device.move(accountOn(device, userName), device.body.rootGroup),
  );

  /// Deletes the recycle bin for good, with everything it holds.
  Future<void> deleteRecycleBin(KdbxFile device) => vault.change(
    device,
    () => device.deletePermanently(device.recycleBin!),
  );

  /// Every device receives the vault of each other one, until they all know everything.
  Future<void> synchronize(List<KdbxFile> devices) async {
    for (final sender in [...devices, ...devices]) {
      for (final receiver in devices) {
        if (receiver != sender) {
          await vault.receive(receiver, from: sender);
        }
      }
    }
  }

  /// Checks that [devices] have the same recycle bin, which is the only group of their
  /// vault, and that it holds [accounts].
  void expectOnlyOneRecycleBin(
    List<KdbxFile> devices, {
    required List<String> accounts,
  }) {
    final recycleBinUuid = devices.first.recycleBin?.uuid;

    for (final device in devices) {
      final group = device.body.rootGroup.groups.single;
      expect(device.recycleBin, group);
      expect(group.uuid, recycleBinUuid);
      expect(group.entries.map(userNameOf), unorderedEquals(accounts));
    }
  }

  void expectNoRecycleBin(List<KdbxFile> devices) {
    for (final device in devices) {
      expect(device.recycleBin, isNull);
      expect(device.body.rootGroup.groups, isEmpty);
    }
  }

  /// Three devices with four accounts, and no recycle bin.
  setUp(() async {
    vault.resetClock();

    await vault.withFakeClock(() async {
      final original = testUtil.createEmptyFile();
      for (final userName in ['first', 'second', 'third', 'kept']) {
        testUtil.createEntry(
          original,
          original.body.rootGroup,
          userName,
          'password',
        );
      }

      [deviceA, deviceB, deviceC] = await vault.shareWith(3, original);
    });
  });

  group('recycle bins created apart', () {
    for (final isDeviceAFirst in [true, false]) {
      final description = isDeviceAFirst ? 'A' : 'B';

      test(
        'become the last one, when $description receives the other one first',
        () => vault.withFakeClock(() async {
          await delete(deviceA, 'first');
          await delete(deviceB, 'second');
          final lastRecycleBinUuid = deviceB.recycleBin!.uuid;

          await synchronize(
            isDeviceAFirst ? [deviceB, deviceA] : [deviceA, deviceB],
          );

          expect(deviceA.recycleBin!.uuid, lastRecycleBinUuid);
          expectOnlyOneRecycleBin(
            [deviceA, deviceB],
            accounts: ['first', 'second'],
          );
        }),
      );
    }

    test(
      'become one on three devices',
      () => vault.withFakeClock(() async {
        await delete(deviceA, 'first');
        await delete(deviceB, 'second');
        await delete(deviceC, 'third');
        await synchronize([deviceA, deviceB, deviceC]);

        expectOnlyOneRecycleBin(
          [deviceA, deviceB, deviceC],
          accounts: ['first', 'second', 'third'],
        );
      }),
    );

    test(
      'become one with the deleted groups, which keep what they hold',
      () => vault.withFakeClock(() async {
        await vault.change(deviceA, () {
          final rootGroup = deviceA.body.rootGroup;
          final folder = deviceA.createGroup(parent: rootGroup, name: 'Banque');
          deviceA.move(accountOn(deviceA, 'first'), folder);
          deviceA.deleteGroup(folder);
        });
        await delete(deviceB, 'second');
        await synchronize([deviceA, deviceB]);

        for (final device in [deviceA, deviceB]) {
          expectOnlyOneRecycleBin([device], accounts: ['second']);

          final folder = device.recycleBin!.groups.single;
          expect(folder.name.get(), 'Banque');
          expect(folder.entries.map(userNameOf), ['first']);
        }
      }),
    );

    test(
      'leave the deleted entries as they are: dates, history and previous group',
      () => vault.withFakeClock(() async {
        await delete(deviceA, 'first');
        final deleted = accountOn(deviceA, 'first');
        final lastMove = deleted.times.locationChanged.get();
        final lastChange = deleted.times.lastModificationTime.get();
        final historyLength = deleted.history.length;

        await delete(deviceB, 'second');
        await synchronize([deviceA, deviceB]);

        for (final device in [deviceA, deviceB]) {
          final entry = accountOn(device, 'first');
          expect(entry.parent, device.recycleBin);
          expect(entry.times.locationChanged.get(), lastMove);
          expect(entry.times.lastModificationTime.get(), lastChange);
          expect(entry.history, hasLength(historyLength));
          expect(entry.previousParentGroup.get(), device.body.rootGroup.uuid);
        }
      }),
    );

    test(
      'do not bring back an entry restored meanwhile',
      () => vault.withFakeClock(() async {
        await delete(deviceA, 'first');
        await delete(deviceB, 'second');
        await vault.receive(deviceB, from: deviceA);

        /* A does not know yet that B has moved this entry to the other recycle bin */
        await restore(deviceA, 'first');
        await synchronize([deviceA, deviceB]);

        for (final device in [deviceA, deviceB]) {
          expectOnlyOneRecycleBin([device], accounts: ['second']);
          expect(accountOn(device, 'first').parent, device.body.rootGroup);
        }
      }),
    );

    test(
      'become one when a group deleted on a device holds the recycle bin of the other '
      'one',
      () => vault.withFakeClock(() async {
        late KdbxUuid folderUuid;
        await vault.change(deviceA, () {
          final rootGroup = deviceA.body.rootGroup;
          final folder = deviceA.createGroup(parent: rootGroup, name: 'Banque');
          folderUuid = folder.uuid;
        });
        await vault.receive(deviceB, from: deviceA);

        await vault.change(
          deviceA,
          () => deviceA.deleteGroup(deviceA.findGroupByUuid(folderUuid)),
        );
        await delete(deviceB, 'second');
        await vault.change(
          deviceB,
          () => deviceB.move(
            deviceB.recycleBin!,
            deviceB.findGroupByUuid(folderUuid),
          ),
        );
        await synchronize([deviceA, deviceB]);

        for (final device in [deviceA, deviceB]) {
          expectOnlyOneRecycleBin([device], accounts: ['second']);
          expect(device.recycleBin!.groups.single.uuid, folderUuid);
        }
      }),
    );
  });

  group('a recycle bin deleted for good on one device', () {
    /// Both devices have the same recycle bin, which holds an account.
    Future<void> shareRecycleBin() async {
      await delete(deviceA, 'third');
      await synchronize([deviceA, deviceB]);
    }

    for (final isKnownTooLate in [true, false]) {
      final description = isKnownTooLate ? 'before' : 'after';

      /// A deletes the recycle bin for good, without knowing that B put an account in it.
      Future<void> deleteApart() async {
        if (isKnownTooLate) {
          await delete(deviceB, 'second');
        }
        await deleteRecycleBin(deviceA);
        if (!isKnownTooLate) {
          await delete(deviceB, 'second');
        }
      }

      test(
        'remains with the only account that the other device put in it $description',
        () => vault.withFakeClock(() async {
          await shareRecycleBin();
          await deleteApart();
          await synchronize([deviceA, deviceB]);

          expectOnlyOneRecycleBin([deviceA, deviceB], accounts: ['second']);
        }),
      );

      test(
        'gives to the next one the account that the other device put in it $description',
        () => vault.withFakeClock(() async {
          await shareRecycleBin();
          await deleteApart();
          await delete(deviceA, 'first');
          await synchronize([deviceA, deviceB]);

          expectOnlyOneRecycleBin(
            [deviceA, deviceB],
            accounts: ['first', 'second'],
          );
        }),
      );
    }

    test(
      'leaves its place to the one of the other device',
      () => vault.withFakeClock(() async {
        await delete(deviceA, 'first');
        await delete(deviceB, 'second');
        await deleteRecycleBin(deviceA);
        await synchronize([deviceA, deviceB]);

        expectOnlyOneRecycleBin([deviceA, deviceB], accounts: ['second']);
      }),
    );

    test(
      'disappears from every device when nobody put anything else in it',
      () => vault.withFakeClock(() async {
        await shareRecycleBin();
        await deleteRecycleBin(deviceA);
        await synchronize([deviceA, deviceB]);

        expectNoRecycleBin([deviceA, deviceB]);
      }),
    );

    test(
      'disappears from every device with the one that it replaced',
      () => vault.withFakeClock(() async {
        await delete(deviceB, 'second');
        await delete(deviceA, 'first');
        await vault.receive(deviceA, from: deviceB);

        /* B still has its own recycle bin, whose content A has just deleted for good */
        await deleteRecycleBin(deviceA);
        await synchronize([deviceA, deviceB]);

        expectNoRecycleBin([deviceA, deviceB]);
      }),
    );
  });

  test(
    'a recycle bin replaced by the user becomes an ordinary group on every device',
    () => vault.withFakeClock(() async {
      await delete(deviceA, 'first');
      await synchronize([deviceA, deviceB]);
      final formerUuid = deviceA.recycleBin!.uuid;

      /* What KeePass 2 does when another group is chosen in its settings */
      late KdbxUuid chosenUuid;
      await vault.change(deviceA, () {
        final rootGroup = deviceA.body.rootGroup;
        final chosen = deviceA.createGroup(parent: rootGroup, name: 'Deleted');
        chosenUuid = chosen.uuid;
        deviceA.body.meta.recycleBinUUID.set(chosenUuid);
        deviceA.refreshRecycleBin();
      });
      await synchronize([deviceA, deviceB]);

      for (final device in [deviceA, deviceB]) {
        expect(device.recycleBin!.uuid, chosenUuid);
        expect(device.recycleBin!.entries, isEmpty);
        expect(accountOn(device, 'first').parent!.uuid, formerUuid);
      }
    }),
  );
}
