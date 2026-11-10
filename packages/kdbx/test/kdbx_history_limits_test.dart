@Tags(['kdbx4'])
library;

import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:kdbx/kdbx.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

/// `HistoryMaxItems` and `HistoryMaxSize` of the meta bound the history of
/// every entry, as in KeePass. Upstream stored them without applying them.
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

  /// A saved file with one entry, so that the next modification of the entry
  /// pushes a history entry.
  Future<({KdbxFile file, KdbxEntry entry})> createSavedFile({
    int? historyMaxItems,
    int? historyMaxSize,
  }) async {
    final file = testUtil.createEmptyFile();
    if (historyMaxItems != null) {
      file.body.meta.historyMaxItems.set(historyMaxItems);
    }
    if (historyMaxSize != null) {
      file.body.meta.historyMaxSize.set(historyMaxSize);
    }
    final entry = testUtil.createEntry(file, file.body.rootGroup, 'user', 'pw');
    await file.save();
    return (file: file, entry: entry);
  }

  /// Changes the title of [entry] and saves, so that the entry is clean again
  /// and the next change pushes a new history entry.
  Future<void> changeTitleAndSave(
    KdbxFile file,
    KdbxEntry entry,
    String title,
  ) async {
    proceedSeconds(10);
    entry.setString(KdbxKeyCommon.TITLE, PlainValue(title));
    await file.save();
  }

  List<String?> historyTitles(KdbxEntry entry) => entry.history
      .map(
        (historyEntry) =>
            historyEntry.getString(KdbxKeyCommon.TITLE)?.getText(),
      )
      .toList();

  group('HistoryMaxItems', () {
    test('caps the history, the oldest entries go first', () async {
      await withClock(fakeClock, () async {
        final saved = await createSavedFile(historyMaxItems: 2);

        for (var i = 1; i <= 4; i++) {
          await changeTitleAndSave(saved.file, saved.entry, 'title $i');
        }

        // the states before 'title 3' and before 'title 4' remain.
        expect(historyTitles(saved.entry), ['title 2', 'title 3']);
      });
    });

    test('zero disables the history', () async {
      await withClock(fakeClock, () async {
        final saved = await createSavedFile(historyMaxItems: 0);

        await changeTitleAndSave(saved.file, saved.entry, 'title 1');
        await changeTitleAndSave(saved.file, saved.entry, 'title 2');

        expect(saved.entry.history, isEmpty);
      });
    });

    test('a negative value means unlimited, as in KeePass', () async {
      await withClock(fakeClock, () async {
        final saved = await createSavedFile(historyMaxItems: -1);

        for (var i = 1; i <= 5; i++) {
          await changeTitleAndSave(saved.file, saved.entry, 'title $i');
        }

        expect(saved.entry.history, hasLength(5));
      });
    });

    test('a file without the setting keeps its whole history', () async {
      await withClock(fakeClock, () async {
        final saved = await createSavedFile();
        saved.file.body.meta.historyMaxItems.remove();
        saved.file.body.meta.historyMaxSize.remove();

        for (var i = 1; i <= 5; i++) {
          await changeTitleAndSave(saved.file, saved.entry, 'title $i');
        }

        expect(saved.entry.history, hasLength(5));
      });
    });

    test('the limit survives a save and a reload', () async {
      await withClock(fakeClock, () async {
        final saved = await createSavedFile(historyMaxItems: 1);
        await changeTitleAndSave(saved.file, saved.entry, 'title 1');
        await changeTitleAndSave(saved.file, saved.entry, 'title 2');

        final reloaded = await testUtil.saveAndRead(saved.file);
        final entry = reloaded.body.rootGroup.entries.single;
        expect(historyTitles(entry), ['title 1']);
        expect(reloaded.body.meta.historyMaxItems.get(), 1);
      });
    });
  });

  group('HistoryMaxSize', () {
    test('drops the oldest entries until the history fits', () async {
      await withClock(fakeClock, () async {
        // Each snapshot with notes weighs 8+4 (UserName) + 8+2 (Password)
        // + 5+100 (Notes) = 127 bytes, the first one without notes 22 bytes.
        final saved = await createSavedFile(
          historyMaxItems: -1,
          historyMaxSize: 260,
        );
        final notes = KdbxKey('Notes');

        for (final letter in ['a', 'b', 'c']) {
          proceedSeconds(10);
          saved.entry.setString(notes, PlainValue(letter * 100));
          await saved.file.save();
        }

        // 22 + 127 + 127 = 276 > 260: the snapshot without notes went away.
        final historyNotes = saved.entry.history
            .map((historyEntry) => historyEntry.getString(notes)?.getText())
            .toList();
        expect(historyNotes, ['a' * 100, 'b' * 100]);

        final historySize = saved.entry.history
            .map((historyEntry) => historyEntry.sizeEstimate)
            .fold(0, (sum, size) => sum + size);
        expect(historySize, lessThanOrEqualTo(260));
      });
    });

    test('counts the binaries of a history entry', () async {
      await withClock(fakeClock, () async {
        final saved = await createSavedFile(
          historyMaxItems: -1,
          historyMaxSize: 1000,
        );
        saved.entry.createBinary(
          isProtected: false,
          name: 'big.bin',
          bytes: Uint8List(900),
        );
        await saved.file.save();
        expect(saved.entry.sizeEstimate, greaterThan(900));

        // the snapshot with the 900 bytes binary does not fit with the next
        // one: only the most recent snapshot stays.
        await changeTitleAndSave(saved.file, saved.entry, 'title 1');
        await changeTitleAndSave(saved.file, saved.entry, 'title 2');

        expect(historyTitles(saved.entry), ['title 1']);
      });
    });

    test('a negative value means unlimited', () async {
      await withClock(fakeClock, () async {
        final saved = await createSavedFile(
          historyMaxItems: -1,
          historyMaxSize: -1,
        );

        for (var i = 1; i <= 3; i++) {
          await changeTitleAndSave(saved.file, saved.entry, 'title $i');
        }

        expect(saved.entry.history, hasLength(3));
      });
    });
  });

  group('merge', () {
    test('the history imported from another file is bounded too', () async {
      await withClock(fakeClock, () async {
        final saved = await createSavedFile(historyMaxItems: 1);
        final bytes = await saved.file.save();
        final deviceB = await testUtil.readKdbxFileBytes(bytes);
        // device B keeps a long history ...
        deviceB.body.meta.historyMaxItems.set(-1);
        final entryOnB = deviceB.body.rootGroup.entries.single;
        for (var i = 1; i <= 3; i++) {
          await changeTitleAndSave(deviceB, entryOnB, 'title $i');
        }
        expect(entryOnB.history, hasLength(3));

        // ... which this file trims to its own limit when it imports it.
        saved.file.merge(await testUtil.saveAndRead(deviceB));

        final entry = saved.file.body.rootGroup.entries.single;
        expect(entry.getString(KdbxKeyCommon.TITLE)!.getText(), 'title 3');
        expect(historyTitles(entry), ['title 2']);
      });
    });
  });
}
