import 'package:clock/clock.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/src/kdbx_object.dart';
import 'package:test/test.dart';

import '../internal/test_utils.dart';

/// Merge of permanent deletions between two devices sharing the same vault.
///
/// KeePass semantics: a permanent deletion is recorded as a `DeletedObject`
/// with its deletion time. On merge, the deletion wins over an object which
/// was not modified after it (the object disappears and the record is kept
/// so that the other device deletes it too), and an object modified after
/// the deletion wins over the deletion (the object comes back and the record
/// is forgotten).
void main() {
  final testUtil = TestUtil();
  var now = DateTime.fromMillisecondsSinceEpoch(0);
  final fakeClock = Clock(() => now);

  void proceedSeconds(int seconds) {
    now = now.add(Duration(seconds: seconds));
  }

  setUp(() {
    now = DateTime.fromMillisecondsSinceEpoch(0);
  });

  /// The same vault loaded on two devices: an entry in the root group and
  /// an entry in a sub group, all created at the current fake time.
  Future<_TwoDevices> createTwoDevices() async {
    final original = testUtil.createEmptyFile();
    final rootGroup = original.body.rootGroup;
    testUtil.createEntry(original, rootGroup, 'root entry', 'secret');
    final subGroup = original.createGroup(parent: rootGroup, name: 'Sub Group');
    testUtil.createEntry(original, subGroup, 'sub entry', 'secret');

    final bytes = await original.save();
    return _TwoDevices(
      deviceA: await testUtil.readKdbxFileBytes(bytes),
      deviceB: await testUtil.readKdbxFileBytes(bytes),
    );
  }

  /// The file of [device] as the other device receives it.
  Future<KdbxFile> sentBy(KdbxFile device) => testUtil.saveAndRead(device);

  KdbxEntry rootEntryOf(KdbxFile file) => file.body.rootGroup.entries.single;

  KdbxEntry? findEntry(KdbxFile file, KdbxUuid uuid) =>
      file.body.rootGroup.getAllEntries().findByUuid(uuid);

  KdbxGroup? findGroup(KdbxFile file, KdbxUuid uuid) =>
      file.body.rootGroup.getAllGroups().findByUuid(uuid);

  String? userNameOf(KdbxEntry entry) =>
      entry.getString(KdbxKeyCommon.USER_NAME)?.getText();

  void changeUserName(KdbxEntry entry, String userName) {
    entry.setString(KdbxKeyCommon.USER_NAME, PlainValue(userName));
  }

  group('entry deleted on device A, device A merges device B', () {
    test(
      'B modified the entry before the deletion: the deletion wins',
      () => withClock(fakeClock, () async {
        final devices = await createTwoDevices();
        final entryUuid = rootEntryOf(devices.deviceA).uuid;

        proceedSeconds(10);
        changeUserName(rootEntryOf(devices.deviceB), 'changed on B');
        final fileFromB = await sentBy(devices.deviceB);

        proceedSeconds(10);
        final deletionTime = now.toUtc();
        devices.deviceA.deletePermanently(rootEntryOf(devices.deviceA));

        final merge = devices.deviceA.merge(fileFromB);

        expect(findEntry(devices.deviceA, entryUuid), isNull);
        final deleted = devices.deviceA.body.deletedObjects.single;
        expect(deleted.uuid, entryUuid);
        expect(deleted.deletionTime.get(), deletionTime);
        expect(merge.warnings, isEmpty);
      }),
    );

    test(
      'B modified the entry after the deletion: the entry comes back',
      () => withClock(fakeClock, () async {
        final devices = await createTwoDevices();
        final entryUuid = rootEntryOf(devices.deviceA).uuid;

        proceedSeconds(10);
        devices.deviceA.deletePermanently(rootEntryOf(devices.deviceA));

        proceedSeconds(10);
        changeUserName(rootEntryOf(devices.deviceB), 'changed on B');
        final fileFromB = await sentBy(devices.deviceB);

        devices.deviceA.merge(fileFromB);

        final restored = findEntry(devices.deviceA, entryUuid);
        expect(restored, isNotNull);
        expect(userNameOf(restored!), 'changed on B');
        expect(devices.deviceA.body.deletedObjects, isEmpty);
      }),
    );
  });

  group('entry deleted on device A, device B merges device A', () {
    test(
      'B modified the entry before the deletion: the entry is deleted on B',
      () => withClock(fakeClock, () async {
        final devices = await createTwoDevices();
        final entryUuid = rootEntryOf(devices.deviceB).uuid;

        proceedSeconds(10);
        changeUserName(rootEntryOf(devices.deviceB), 'changed on B');

        proceedSeconds(10);
        final deletionTime = now.toUtc();
        devices.deviceA.deletePermanently(rootEntryOf(devices.deviceA));
        final fileFromA = await sentBy(devices.deviceA);

        // the deletion record must keep its original time, not the merge time.
        proceedSeconds(10);
        final merge = devices.deviceB.merge(fileFromA);

        expect(findEntry(devices.deviceB, entryUuid), isNull);
        final deleted = devices.deviceB.body.deletedObjects.single;
        expect(deleted.uuid, entryUuid);
        expect(deleted.deletionTime.get(), deletionTime);
        expect(merge.warnings, isEmpty);
      }),
    );

    test(
      'B modified the entry after the deletion: the entry is kept on B',
      () => withClock(fakeClock, () async {
        final devices = await createTwoDevices();
        final entryUuid = rootEntryOf(devices.deviceB).uuid;

        proceedSeconds(10);
        devices.deviceA.deletePermanently(rootEntryOf(devices.deviceA));
        final fileFromA = await sentBy(devices.deviceA);

        proceedSeconds(10);
        changeUserName(rootEntryOf(devices.deviceB), 'changed on B');

        devices.deviceB.merge(fileFromA);

        final kept = findEntry(devices.deviceB, entryUuid);
        expect(kept, isNotNull);
        expect(userNameOf(kept!), 'changed on B');
        expect(devices.deviceB.body.deletedObjects, isEmpty);
      }),
    );
  });

  test(
    'an entry moved on B after its deletion is kept on both devices, even when B then '
    'receives the version that A had before',
    () => withClock(fakeClock, () async {
      final _TwoDevices(:deviceA, :deviceB) = await createTwoDevices();
      final entryUuid = rootEntryOf(deviceA).uuid;

      proceedSeconds(10);
      deviceA.deleteEntry(rootEntryOf(deviceA));
      final sentBeforeDeletion = await sentBy(deviceA);

      proceedSeconds(10);
      deviceA.deletePermanently(findEntry(deviceA, entryUuid)!);

      /* Both versions have the same content: B takes the date of the one it receives */
      proceedSeconds(10);
      final subGroup = deviceB.body.rootGroup.groups.single;
      deviceB.move(rootEntryOf(deviceB), subGroup);
      deviceB.merge(sentBeforeDeletion);

      deviceA.merge(await sentBy(deviceB));
      deviceB.merge(await sentBy(deviceA));

      for (final device in [deviceA, deviceB]) {
        expect(findEntry(device, entryUuid)?.parent?.uuid, subGroup.uuid);
        expect(device.body.deletedObjects, isEmpty);
      }
    }),
  );

  group('group deleted permanently on device A', () {
    test(
      'nothing modified inside after the deletion: the group stays deleted '
      'on both devices',
      () => withClock(fakeClock, () async {
        final devices = await createTwoDevices();
        final subGroup = devices.deviceA.body.rootGroup.groups.single;
        final subGroupUuid = subGroup.uuid;
        final subEntryUuid = subGroup.entries.single.uuid;

        proceedSeconds(10);
        devices.deviceA.deletePermanently(subGroup);
        expect(devices.deviceA.body.deletedObjects, hasLength(2));

        devices.deviceA.merge(await sentBy(devices.deviceB));
        expect(findGroup(devices.deviceA, subGroupUuid), isNull);
        expect(findEntry(devices.deviceA, subEntryUuid), isNull);
        expect(devices.deviceA.body.deletedObjects, hasLength(2));

        devices.deviceB.merge(await sentBy(devices.deviceA));
        expect(findGroup(devices.deviceB, subGroupUuid), isNull);
        expect(findEntry(devices.deviceB, subEntryUuid), isNull);
        expect(
          devices.deviceB.body.deletedObjects.map((deleted) => deleted.uuid),
          unorderedEquals([subGroupUuid, subEntryUuid]),
        );
      }),
    );

    test(
      'an entry inside was modified on B after the deletion: the group and '
      'the entry come back',
      () => withClock(fakeClock, () async {
        final devices = await createTwoDevices();
        final subGroupUuid = devices.deviceA.body.rootGroup.groups.single.uuid;

        proceedSeconds(10);
        devices.deviceA.deletePermanently(
          devices.deviceA.body.rootGroup.groups.single,
        );

        proceedSeconds(10);
        final subEntryOnB =
            devices.deviceB.body.rootGroup.groups.single.entries.single;
        changeUserName(subEntryOnB, 'changed on B');

        devices.deviceA.merge(await sentBy(devices.deviceB));

        final restoredGroup = findGroup(devices.deviceA, subGroupUuid);
        expect(restoredGroup, isNotNull);
        expect(restoredGroup!.entries, hasLength(1));
        expect(userNameOf(restoredGroup.entries.single), 'changed on B');
        expect(devices.deviceA.body.deletedObjects, isEmpty);
      }),
    );

    test(
      'a new entry was created inside on B after the deletion: the group '
      'comes back with the new entry only',
      () => withClock(fakeClock, () async {
        final devices = await createTwoDevices();
        final subGroupOnA = devices.deviceA.body.rootGroup.groups.single;
        final subGroupUuid = subGroupOnA.uuid;
        final oldEntryUuid = subGroupOnA.entries.single.uuid;

        proceedSeconds(10);
        devices.deviceA.deletePermanently(subGroupOnA);

        proceedSeconds(10);
        final newEntry = testUtil.createEntry(
          devices.deviceB,
          devices.deviceB.body.rootGroup.groups.single,
          'new on B',
          'secret',
        );

        devices.deviceA.merge(await sentBy(devices.deviceB));

        final restoredGroup = findGroup(devices.deviceA, subGroupUuid);
        expect(restoredGroup, isNotNull);
        expect(
          restoredGroup!.entries.map((entry) => entry.uuid),
          [newEntry.uuid],
        );
        expect(findEntry(devices.deviceA, oldEntryUuid), isNull);
        expect(
          devices.deviceA.body.deletedObjects.map((deleted) => deleted.uuid),
          [oldEntryUuid],
        );
      }),
    );
  });

  group('deletion records survive a save', () {
    test(
      'the record is written, read back, and still wins at the next merge',
      () => withClock(fakeClock, () async {
        final devices = await createTwoDevices();
        final entryUuid = rootEntryOf(devices.deviceA).uuid;

        proceedSeconds(10);
        final deletionTime = now.toUtc();
        devices.deviceA.deletePermanently(rootEntryOf(devices.deviceA));
        devices.deviceA.merge(await sentBy(devices.deviceB));

        final reloadedA = await testUtil.saveAndRead(devices.deviceA);
        final deleted = reloadedA.body.deletedObjects.single;
        expect(deleted.uuid, entryUuid);
        expect(deleted.deletionTime.get(), deletionTime);

        // B still has the entry: it must not come back on A.
        proceedSeconds(10);
        reloadedA.merge(await sentBy(devices.deviceB));
        expect(findEntry(reloadedA, entryUuid), isNull);
        expect(reloadedA.body.deletedObjects, hasLength(1));
      }),
    );

    test(
      'a full round trip between the devices does not resurrect the entry',
      () => withClock(fakeClock, () async {
        final devices = await createTwoDevices();
        final entryUuid = rootEntryOf(devices.deviceA).uuid;

        proceedSeconds(10);
        devices.deviceA.deletePermanently(rootEntryOf(devices.deviceA));

        // B receives the deletion, then A receives B's file, twice.
        for (var round = 0; round < 2; round++) {
          proceedSeconds(10);
          devices.deviceB.merge(await sentBy(devices.deviceA));
          proceedSeconds(10);
          devices.deviceA.merge(await sentBy(devices.deviceB));
        }

        expect(findEntry(devices.deviceA, entryUuid), isNull);
        expect(findEntry(devices.deviceB, entryUuid), isNull);
        expect(devices.deviceA.body.deletedObjects, hasLength(1));
        expect(devices.deviceB.body.deletedObjects, hasLength(1));
      }),
    );
  });
}

/// The two devices of a test, each holding its own copy of the vault.
class _TwoDevices {
  _TwoDevices({required this.deviceA, required this.deviceB});

  final KdbxFile deviceA;
  final KdbxFile deviceB;
}
