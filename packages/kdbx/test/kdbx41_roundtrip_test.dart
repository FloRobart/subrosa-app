@Tags(['kdbx4'])
library;

import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:kdbx/kdbx.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

/// Round trip of the kdbx 4.1 fields which upstream dropped on save: the
/// name and the last modification time of the custom icons, and the last
/// modification time of the custom data items.
void main() {
  final testUtil = TestUtil();

  var now = DateTime.utc(2024, 3, 1, 12, 0, 0);
  final fakeClock = Clock(() => now);

  void proceedSeconds(int seconds) {
    now = now.add(Duration(seconds: seconds));
  }

  setUp(() {
    now = DateTime.utc(2024, 3, 1, 12, 0, 0);
  });

  /// The keeweb fixture is a kdbx 4.1 file.
  Future<KdbxFile> readKdbx41File() async {
    final file = await testUtil.readKdbxFile('test/kdbx4_keeweb.kdbx');
    expect(file.header.version, KdbxVersion.V4_1);
    return file;
  }

  KdbxCustomIcon createIcon({
    required KdbxUuid uuid,
    required String name,
    required DateTime lastModificationTime,
    int firstByte = 1,
  }) => KdbxCustomIcon(
    uuid: uuid,
    data: Uint8List.fromList([firstByte, 2, 3]),
    name: name,
    lastModificationTime: lastModificationTime,
  );

  group('custom icons', () {
    test(
      'name and last modification time survive a save and a reload',
      () async {
        final file = await readKdbx41File();
        final modifiedAt = DateTime.utc(2024, 3, 1, 12, 30, 15);
        final icon = createIcon(
          uuid: KdbxUuid.random(),
          name: 'Bank',
          lastModificationTime: modifiedAt,
        );
        file.body.rootGroup.entries.first.customIcon = icon;

        final reloaded = await testUtil.saveAndRead(file);

        final reloadedIcon = reloaded.body.meta.customIcons[icon.uuid]!;
        expect(reloadedIcon.data, [1, 2, 3]);
        expect(reloadedIcon.name, 'Bank');
        expect(reloadedIcon.lastModificationTime, modifiedAt);
        expect(reloaded.body.rootGroup.entries.first.customIcon!.name, 'Bank');
      },
    );

    test('an icon without them is written as before', () async {
      final file = await readKdbx41File();
      final icon = KdbxCustomIcon(
        uuid: KdbxUuid.random(),
        data: Uint8List.fromList([1, 2, 3]),
      );
      file.body.rootGroup.entries.first.customIcon = icon;

      final reloaded = await testUtil.saveAndRead(file);

      final reloadedIcon = reloaded.body.meta.customIcons[icon.uuid]!;
      expect(reloadedIcon.name, isNull);
      expect(reloadedIcon.lastModificationTime, isNull);
    });

    test('a kdbx 4.0 file does not write them, like KeePass', () async {
      final file = testUtil.createEmptyFile();
      expect(file.header.version, KdbxVersion.V4);
      final icon = createIcon(
        uuid: KdbxUuid.random(),
        name: 'Bank',
        lastModificationTime: now,
      );
      testUtil.createEntry(file, file.body.rootGroup, 'user', 'pw').customIcon =
          icon;

      final reloaded = await testUtil.saveAndRead(file);

      final reloadedIcon = reloaded.body.meta.customIcons[icon.uuid]!;
      expect(reloadedIcon.data, [1, 2, 3]);
      expect(reloadedIcon.name, isNull);
      expect(reloadedIcon.lastModificationTime, isNull);
    });

    test(
      'a merge keeps the most recently modified version of an icon',
      () async {
        final original = await readKdbx41File();
        final bytes = await original.save();
        final deviceA = await testUtil.readKdbxFileBytes(bytes);
        final deviceB = await testUtil.readKdbxFileBytes(bytes);
        final iconUuid = KdbxUuid.random();

        deviceA.body.rootGroup.entries.first.customIcon = createIcon(
          uuid: iconUuid,
          name: 'old name',
          lastModificationTime: DateTime.utc(2024, 1, 1),
          firstByte: 1,
        );
        deviceB.body.rootGroup.entries.first.customIcon = createIcon(
          uuid: iconUuid,
          name: 'new name',
          lastModificationTime: DateTime.utc(2024, 6, 1),
          firstByte: 2,
        );

        // the newer icon of B replaces the one of A ...
        deviceA.merge(await testUtil.saveAndRead(deviceB));
        final mergedIntoA = deviceA.body.meta.customIcons[iconUuid]!;
        expect(mergedIntoA.name, 'new name');
        expect(mergedIntoA.data, [2, 2, 3]);
        expect(mergedIntoA.lastModificationTime, DateTime.utc(2024, 6, 1));

        // ... and the older icon of A does not replace the one of B.
        deviceB.merge(await testUtil.saveAndRead(deviceA));
        final mergedIntoB = deviceB.body.meta.customIcons[iconUuid]!;
        expect(mergedIntoB.name, 'new name');
        expect(mergedIntoB.data, [2, 2, 3]);
      },
    );

    test('an undated icon counts as the oldest one in a merge', () {
      final undated = KdbxCustomIcon(
        uuid: KdbxUuid.random(),
        data: Uint8List(0),
      );
      final dated = createIcon(
        uuid: undated.uuid,
        name: 'dated',
        lastModificationTime: DateTime.utc(2024, 1, 1),
      );

      expect(dated.isNewerThan(undated), isTrue);
      expect(undated.isNewerThan(dated), isFalse);
      expect(undated.isNewerThan(undated), isFalse);
    });
  });

  group('custom data', () {
    test('an item set here is stamped with the current time', () {
      withClock(fakeClock, () {
        final file = testUtil.createEmptyFile();
        final customData = file.body.meta.customData;

        customData['SubRosa.Setting'] = 'on';

        expect(customData['SubRosa.Setting'], 'on');
        expect(customData.lastModificationTimeOf('SubRosa.Setting'), now);
        expect(customData.lastModificationTimeOf('unknown'), isNull);
      });
    });

    test('the last modification time of a meta item survives a save and a '
        'reload', () async {
      await withClock(fakeClock, () async {
        final file = await readKdbx41File();
        file.body.meta.customData['SubRosa.Setting'] = 'on';

        final reloaded = await testUtil.saveAndRead(file);

        final customData = reloaded.body.meta.customData;
        expect(customData['SubRosa.Setting'], 'on');
        expect(customData.lastModificationTimeOf('SubRosa.Setting'), now);
      });
    });

    test('the last modification time of an entry item survives a save and a '
        'reload', () async {
      await withClock(fakeClock, () async {
        final file = await readKdbx41File();
        final entry = file.body.rootGroup.entries.first;
        entry.customData['SubRosa.Entry'] = 'value';

        final reloaded = await testUtil.saveAndRead(file);

        final customData = reloaded.body.rootGroup.entries.first.customData;
        expect(customData['SubRosa.Entry'], 'value');
        expect(customData.lastModificationTimeOf('SubRosa.Entry'), now);
      });
    });

    test(
      'a kdbx 4.0 file does not write the item times, like KeePass',
      () async {
        await withClock(fakeClock, () async {
          final file = testUtil.createEmptyFile();
          file.body.meta.customData['SubRosa.Setting'] = 'on';

          final reloaded = await testUtil.saveAndRead(file);

          final customData = reloaded.body.meta.customData;
          expect(customData['SubRosa.Setting'], 'on');
          expect(customData.lastModificationTimeOf('SubRosa.Setting'), isNull);
        });
      },
    );

    test('a merge takes the item with the most recent time, whatever the '
        'settings change time says', () async {
      await withClock(fakeClock, () async {
        final original = await readKdbx41File();
        final bytes = await original.save();
        final deviceA = await testUtil.readKdbxFileBytes(bytes);
        final deviceB = await testUtil.readKdbxFileBytes(bytes);

        // B sets the item first ...
        proceedSeconds(10);
        deviceB.body.meta.customData['SubRosa.Setting'] = 'from B';
        final setOnB = now;

        // ... A sets it afterwards ...
        proceedSeconds(10);
        deviceA.body.meta.customData['SubRosa.Setting'] = 'from A';
        final setOnA = now;

        // ... but B changed its settings most recently, which used to make
        // its items win regardless.
        proceedSeconds(10);
        deviceB.body.meta.settingsChanged.setToNow();

        deviceA.merge(await testUtil.saveAndRead(deviceB));

        final mergedIntoA = deviceA.body.meta.customData;
        expect(mergedIntoA['SubRosa.Setting'], 'from A');
        expect(mergedIntoA.lastModificationTimeOf('SubRosa.Setting'), setOnA);

        deviceB.merge(await testUtil.saveAndRead(deviceA));

        final mergedIntoB = deviceB.body.meta.customData;
        expect(mergedIntoB['SubRosa.Setting'], 'from A');
        expect(mergedIntoB.lastModificationTimeOf('SubRosa.Setting'), setOnA);
        expect(setOnB.isBefore(setOnA), isTrue);
      });
    });

    test('a merge imports an item unknown here, with its time', () async {
      await withClock(fakeClock, () async {
        final original = await readKdbx41File();
        final bytes = await original.save();
        final deviceA = await testUtil.readKdbxFileBytes(bytes);
        final deviceB = await testUtil.readKdbxFileBytes(bytes);

        proceedSeconds(10);
        deviceB.body.meta.customData['SubRosa.OnlyOnB'] = 'value';

        deviceA.merge(await testUtil.saveAndRead(deviceB));

        final mergedIntoA = deviceA.body.meta.customData;
        expect(mergedIntoA['SubRosa.OnlyOnB'], 'value');
        expect(mergedIntoA.lastModificationTimeOf('SubRosa.OnlyOnB'), now);
      });
    });
  });
}
