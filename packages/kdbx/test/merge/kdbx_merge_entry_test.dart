import 'dart:typed_data';

import 'package:kdbx/kdbx.dart';
import 'package:kdbx/src/kdbx_xml.dart';
import 'package:test/test.dart';

import '../internal/shared_vault.dart';
import '../internal/test_utils.dart';

/// Merge of one entry between two devices sharing the same vault.
///
/// What each device changed since their last common version is kept, value by value.
/// When both changed the same value, the most recent one wins, and the version of the
/// other device stays in the history.
void main() {
  const fingerprint = KdbxKey('F-Droid empreinte SHA-256');
  const pin = KdbxKey('Code PIN');
  const notes = KdbxKey('Notes');
  const password = KdbxKeyCommon.PASSWORD;

  final testUtil = TestUtil();
  final vault = SharedVault();
  final receive = vault.receive;

  setUp(vault.resetClock);

  KdbxEntry entryOf(KdbxFile device) =>
      device.body.rootGroup.getAllEntries().single;

  KdbxGroup folderOf(KdbxFile device) => device.body.rootGroup.groups
      .firstWhere((group) => group.name.get() == 'Applications');

  String? textOf(KdbxFile device, KdbxKey key) =>
      entryOf(device).getString(key)?.getText();

  DateTime? modificationDateOf(KdbxFile device) =>
      entryOf(device).times.lastModificationTime.get();

  Iterable<String?> textsInHistory(KdbxFile device, KdbxKey key) {
    final history = entryOf(device).history;
    return history.map((version) => version.getString(key)?.getText());
  }

  void addFingerprint(KdbxEntry entry) =>
      entry.setString(fingerprint, PlainValue('43:23:8D'));

  void changeNotes(KdbxEntry entry) =>
      entry.setString(notes, PlainValue('changed notes'));

  void setPassword(KdbxEntry entry, String value) =>
      entry.setString(password, ProtectedValue.fromString(value));

  /// Changes the entry of [device] a minute later, then saves it.
  Future<void> change(
    KdbxFile device,
    void Function(KdbxEntry entry) applyChange,
  ) => vault.change(device, () => applyChange(entryOf(device)));

  /// The same vault on two devices: an empty folder, and an entry in the root group.
  Future<({KdbxFile deviceA, KdbxFile deviceB})> createTwoDevices({
    void Function(KdbxFile file)? prepare,
  }) async {
    final original = testUtil.createEmptyFile();
    final rootGroup = original.body.rootGroup;
    original.createGroup(parent: rootGroup, name: 'Applications');
    testUtil.createEntry(original, rootGroup, 'user', 'initial password');
    prepare?.call(original);

    final [deviceA, deviceB] = await vault.shareWith(2, original);
    return (deviceA: deviceA, deviceB: deviceB);
  }

  group('an entry changed on both devices', () {
    for (final (order, changeOnA, changeOnB) in [
      ('first', addFingerprint, changeNotes),
      ('last', changeNotes, addFingerprint),
    ]) {
      test(
        'keeps the string added $order and the notes changed on the other device',
        () => vault.withFakeClock(() async {
          final (:deviceA, :deviceB) = await createTwoDevices();

          await change(deviceA, changeOnA);
          await change(deviceB, changeOnB);
          await receive(deviceB, from: deviceA);
          await receive(deviceA, from: deviceB);

          for (final device in [deviceA, deviceB]) {
            final saved = await testUtil.saveAndRead(device);
            expect(textOf(saved, fingerprint), '43:23:8D');
            expect(textOf(saved, notes), 'changed notes');
          }
        }),
      );
    }

    test(
      'does not bring back a string removed on one device',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices(
          prepare: (file) => addFingerprint(entryOf(file)),
        );

        await change(deviceA, (entry) => entry.removeString(fingerprint));
        await change(deviceB, changeNotes);
        await receive(deviceB, from: deviceA);

        expect(textOf(deviceB, fingerprint), isNull);
        expect(textOf(deviceB, notes), 'changed notes');
      }),
    );

    test(
      'keeps the last value typed for a string changed on both, the other one stays '
      'in the history',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        await change(deviceA, (entry) => setPassword(entry, 'typed first'));
        await change(deviceB, (entry) => setPassword(entry, 'typed last'));

        /* A later change of something else does not make the first password recent */
        await change(deviceA, changeNotes);
        await receive(deviceA, from: deviceB);
        await receive(deviceB, from: deviceA);

        for (final device in [deviceA, deviceB]) {
          expect(textOf(device, password), 'typed last');
          expect(textOf(device, notes), 'changed notes');
          expect(textsInHistory(device, password), contains('typed first'));
        }
      }),
    );

    test(
      'keeps the last value typed, even when it is one that was replaced before',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        await change(deviceA, (entry) => setPassword(entry, 'typed again'));
        await change(
          deviceA,
          (entry) => setPassword(entry, 'typed by mistake'),
        );
        await change(deviceB, (entry) => setPassword(entry, 'typed on B'));
        await change(deviceA, (entry) => setPassword(entry, 'typed again'));
        await receive(deviceB, from: deviceA);

        expect(textOf(deviceB, password), 'typed again');
        expect(textsInHistory(deviceB, password), contains('typed on B'));
      }),
    );

    test(
      'keeps the last value typed, even when the first one was merged later with '
      'another change',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        await change(deviceA, (entry) => setPassword(entry, 'typed first'));
        await change(deviceB, addFingerprint);
        final sentByB = await testUtil.saveAndRead(deviceB);
        await change(deviceB, (entry) => setPassword(entry, 'typed last'));

        /* The history of A mixes the versions of both devices */
        await change(deviceA, changeNotes);
        await receive(deviceA, from: sentByB);
        await receive(deviceB, from: deviceA);

        expect(textOf(deviceB, password), 'typed last');
        expect(textOf(deviceB, notes), 'changed notes');
        expect(textsInHistory(deviceB, password), contains('typed first'));
      }),
    );

    test(
      'keeps the last value typed, even when a third device merged the first one later',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();
        final deviceC = await testUtil.saveAndRead(deviceA);

        await change(deviceA, (entry) => setPassword(entry, 'typed first'));
        await change(deviceB, (entry) => setPassword(entry, 'typed last'));

        /* The merged version is the most recent one, not the password it holds */
        await change(deviceC, changeNotes);
        await receive(deviceC, from: deviceA);
        await receive(deviceB, from: deviceC);

        expect(textOf(deviceB, password), 'typed last');
        expect(textOf(deviceB, notes), 'changed notes');
        expect(textsInHistory(deviceB, password), contains('typed first'));
      }),
    );

    test(
      'keeps a string changed on one device and removed later on the other one',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices(
          prepare: (file) => addFingerprint(entryOf(file)),
        );

        await change(
          deviceA,
          (entry) => entry.setString(fingerprint, PlainValue('new value')),
        );
        await change(deviceB, (entry) => entry.removeString(fingerprint));
        await receive(deviceB, from: deviceA);

        expect(textOf(deviceB, fingerprint), 'new value');
      }),
    );

    test(
      'keeps the attachments, the appearance, the expiry and the custom data too',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();
        final expiryDate = DateTime.utc(2030);

        await change(deviceA, (entry) {
          entry.createBinary(
            isProtected: false,
            name: 'key.pem',
            bytes: Uint8List.fromList([1, 2, 3]),
          );
          entry.icon.set(KdbxIcon.Star);
          entry.tags.set('android');
          entry.foregroundColor.set(KdbxColor.parse('#FF0000'));
          entry.times.expires.set(true);
          entry.times.expiryTime.set(expiryDate);
          entry.customData['app'] = 'value';
        });
        await change(deviceB, addFingerprint);
        await receive(deviceB, from: deviceA);

        final merged = entryOf(await testUtil.saveAndRead(deviceB));
        expect(merged.getString(fingerprint)?.getText(), '43:23:8D');
        expect(merged.getBinary(const KdbxKey('key.pem'))?.value, [1, 2, 3]);
        expect(merged.icon.get(), KdbxIcon.Star);
        expect(merged.tags.get(), 'android');
        expect(merged.foregroundColor.get(), KdbxColor.parse('#FF0000'));
        expect(merged.times.expires.get(), isTrue);
        expect(merged.times.expiryTime.get(), expiryDate);
        expect(merged.customData['app'], 'value');
      }),
    );

    test(
      'keeps the changes made on both devices during the same second',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        vault.proceedMinutes(1);
        addFingerprint(entryOf(deviceA));
        changeNotes(entryOf(deviceB));
        await receive(deviceB, from: deviceA);
        await receive(deviceA, from: deviceB);

        for (final device in [deviceA, deviceB]) {
          expect(textOf(device, fingerprint), '43:23:8D');
          expect(textOf(device, notes), 'changed notes');
        }
      }),
    );

    test(
      'keeps every string when the history holds no common version',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices(
          prepare: (file) => file.body.meta.historyMaxItems.set(0),
        );

        await change(deviceA, addFingerprint);
        await change(
          deviceB,
          (entry) => entry.setString(pin, ProtectedValue.fromString('1234')),
        );
        await receive(deviceB, from: deviceA);

        expect(textOf(deviceB, fingerprint), '43:23:8D');
        expect(textOf(deviceB, pin), '1234');
      }),
    );

    test(
      'loses the string removed on one device when the other one changed nothing, '
      'even without history',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices(
          prepare: (file) {
            file.body.meta.historyMaxItems.set(0);
            addFingerprint(entryOf(file));
          },
        );

        await change(deviceA, (entry) => entry.removeString(fingerprint));
        await receive(deviceB, from: deviceA, hasOwnChanges: false);

        expect(textOf(deviceB, fingerprint), isNull);
      }),
    );

    test(
      'keeps the string added after the version received, even without history and '
      'when the file is said to hold no change of its own',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices(
          prepare: (file) => file.body.meta.historyMaxItems.set(0),
        );

        await change(deviceA, changeNotes);
        await change(deviceB, addFingerprint);
        await receive(deviceB, from: deviceA, hasOwnChanges: false);

        expect(textOf(deviceB, fingerprint), '43:23:8D');
        expect(textOf(deviceB, notes), 'changed notes');
      }),
    );

    test(
      'gives a version more recent than both, which the other device takes as it is',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();
        await change(deviceA, addFingerprint);

        /* The clock of B is late: its merge happens "before" the change of A */
        final changedOnA = modificationDateOf(deviceA)!;
        vault.now = SharedVault.start.subtract(const Duration(hours: 1));
        await change(deviceB, changeNotes);
        await receive(deviceB, from: deviceA);

        final merged = modificationDateOf(deviceB)!;
        expect(merged.isAfter(changedOnA), isTrue);

        await receive(deviceA, from: deviceB);
        expect(modificationDateOf(deviceA), merged);
        expect(textOf(deviceA, notes), 'changed notes');
      }),
    );

    test(
      'is not dated from the merge, which would win over a real change',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();
        await change(deviceA, addFingerprint);
        await change(deviceB, changeNotes);
        final sentByA = await testUtil.saveAndRead(deviceA);

        /* A changes the notes too, before B merges what A sent first */
        await change(
          deviceA,
          (entry) => entry.setString(notes, PlainValue('last notes')),
        );
        await receive(deviceB, from: sentByA);
        await receive(deviceB, from: deviceA);

        expect(textOf(deviceB, notes), 'last notes');
        expect(textsInHistory(deviceB, notes), contains('changed notes'));
      }),
    );
  });

  group('a version received from the other device', () {
    test(
      'keeps its date, so that a change made before its arrival is not lost',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();
        await change(deviceA, changeNotes);
        final firstVersion = await testUtil.saveAndRead(deviceA);
        final firstDate = modificationDateOf(deviceA);
        await change(deviceA, addFingerprint);

        /* B gets the first version after A made the second one */
        await receive(deviceB, from: firstVersion);
        expect(modificationDateOf(deviceB), firstDate);

        await receive(deviceB, from: deviceA);
        expect(textOf(deviceB, fingerprint), '43:23:8D');
      }),
    );

    test(
      'replaces the version it was made from, even with a late clock',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();
        await change(deviceA, changeNotes);
        await receive(deviceB, from: deviceA);

        vault.now = SharedVault.start.subtract(const Duration(hours: 1));
        await change(deviceB, addFingerprint);
        await receive(deviceA, from: deviceB);

        expect(textOf(deviceA, fingerprint), '43:23:8D');
      }),
    );
  });

  /* Until patch 18, a device dated from the merge every version it received: the two
     devices hold the same version under two dates */
  group('a version dated again by a previous version of SubRosa', () {
    /// Gives a new date to the current version of [device], a minute later.
    Future<void> dateAgain(KdbxFile device) async {
      vault.proceedMinutes(1);
      entryOf(device).times.lastModificationTime.set(vault.now);
      await device.save();
    }

    test(
      'takes the date of the other device, without a second copy in the history',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();
        await change(deviceA, addFingerprint);
        await receive(deviceB, from: deviceA);
        await dateAgain(deviceB);

        await receive(deviceB, from: deviceA);

        expect(modificationDateOf(deviceB), modificationDateOf(deviceA));
        expect(entryOf(deviceB).history, hasLength(1));
      }),
    );

    test(
      'is still the common version of the changes made on both devices',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();
        await change(deviceA, addFingerprint);
        await receive(deviceB, from: deviceA);
        await dateAgain(deviceB);

        await change(deviceA, (entry) => entry.removeString(fingerprint));
        await change(deviceB, changeNotes);
        await receive(deviceB, from: deviceA);

        expect(textOf(deviceB, fingerprint), isNull);
        expect(textOf(deviceB, notes), 'changed notes');
      }),
    );

    for (final (name, isReceivedLate) in [
      ('made after', false),
      ('made before', true),
    ]) {
      test(
        'is replaced by a version $name its new date',
        () => vault.withFakeClock(() async {
          final (:deviceA, :deviceB) = await createTwoDevices();
          await change(deviceA, (entry) {
            addFingerprint(entry);
            changeNotes(entry);
          });
          await receive(deviceB, from: deviceA);

          Future<void> changeOnA() => change(deviceA, (entry) {
            entry.removeString(fingerprint);
            entry.setString(notes, PlainValue('last notes'));
          });
          if (isReceivedLate) {
            await changeOnA();
            await dateAgain(deviceB);
          } else {
            await dateAgain(deviceB);
            await changeOnA();
          }

          final sentByA = await testUtil.saveAndRead(deviceA);
          await receive(deviceA, from: deviceB);
          await receive(deviceB, from: sentByA);

          for (final device in [deviceA, deviceB]) {
            expect(textOf(device, fingerprint), isNull);
            expect(textOf(device, notes), 'last notes');
          }
        }),
      );
    }
  });

  group('an entry moved to another group', () {
    test(
      'keeps what was changed along with the move',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        await change(deviceA, (entry) {
          addFingerprint(entry);
          setPassword(entry, 'new password');
          deviceA.move(entry, folderOf(deviceA));
        });
        await receive(deviceB, from: deviceA);

        expect(entryOf(deviceB).parent, folderOf(deviceB));
        expect(textOf(deviceB, fingerprint), '43:23:8D');
        expect(textOf(deviceB, password), 'new password');
        expect(modificationDateOf(deviceB), modificationDateOf(deviceA));
      }),
    );

    test(
      'takes the string added on the other device before the move',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        await change(deviceA, addFingerprint);
        await change(
          deviceB,
          (entry) => deviceB.move(entry, folderOf(deviceB)),
        );
        await receive(deviceB, from: deviceA);
        await receive(deviceA, from: deviceB);

        for (final device in [deviceA, deviceB]) {
          expect(entryOf(device).parent, folderOf(device));
          expect(textOf(device, fingerprint), '43:23:8D');
        }
      }),
    );

    test(
      'stays there on both devices when the other one changed it later',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        await change(
          deviceA,
          (entry) => deviceA.move(entry, folderOf(deviceA)),
        );
        await change(deviceB, addFingerprint);
        await receive(deviceA, from: deviceB);
        await receive(deviceB, from: deviceA);

        for (final device in [deviceA, deviceB]) {
          expect(entryOf(device).parent, folderOf(device));
          expect(textOf(device, fingerprint), '43:23:8D');
        }
      }),
    );

    test(
      'leaves the recycle bin when it is still in place on another device with the same '
      'date',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        /* Until patch 18, A then took the date of the place that the entry has on B */
        final lastMove = entryOf(deviceA).times.locationChanged.get();
        await change(deviceA, deviceA.deleteEntry);
        entryOf(deviceA).times.locationChanged.set(lastMove);

        await change(deviceB, changeNotes);
        await receive(deviceB, from: deviceA);
        await receive(deviceA, from: deviceB);

        for (final device in [deviceA, deviceB]) {
          expect(entryOf(device).parent, device.body.rootGroup);
          expect(textOf(device, notes), 'changed notes');
        }
      }),
    );

    test(
      'does not hide the changes made on both devices after the move',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();
        await change(deviceB, addFingerprint);

        /* The move gives a new date to the version of A, which has no fingerprint */
        await change(
          deviceA,
          (entry) => deviceA.move(entry, folderOf(deviceA)),
        );
        await receive(deviceA, from: deviceB);
        await receive(deviceB, from: deviceA);

        await change(
          deviceB,
          (entry) => entry.setString(fingerprint, PlainValue('new value')),
        );
        await change(deviceA, changeNotes);
        await receive(deviceA, from: deviceB);

        expect(textOf(deviceA, fingerprint), 'new value');
        expect(textOf(deviceA, notes), 'changed notes');
      }),
    );

    test(
      'does not win over a value typed later on the other device',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        await change(deviceA, (entry) => setPassword(entry, 'typed first'));
        await change(deviceB, (entry) => setPassword(entry, 'typed last'));
        await change(
          deviceA,
          (entry) => deviceA.move(entry, folderOf(deviceA)),
        );
        await receive(deviceA, from: deviceB);
        await receive(deviceB, from: deviceA);

        for (final device in [deviceA, deviceB]) {
          expect(textOf(device, password), 'typed last');
          expect(entryOf(device).parent, folderOf(device));
        }
      }),
    );

    test(
      'does not bring back a string removed after the move',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();
        await change(deviceB, addFingerprint);
        await change(
          deviceA,
          (entry) => deviceA.move(entry, folderOf(deviceA)),
        );
        await receive(deviceA, from: deviceB);

        /* Without the fingerprint, B is back to the content that A moved */
        await change(deviceB, (entry) => entry.removeString(fingerprint));
        await change(deviceA, changeNotes);
        await receive(deviceB, from: deviceA);

        expect(textOf(deviceB, fingerprint), isNull);
        expect(textOf(deviceB, notes), 'changed notes');
      }),
    );

    test(
      'does not bring back a string removed while the other device moved it',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices(
          prepare: (file) => addFingerprint(entryOf(file)),
        );

        /* A takes the fingerprint away and puts it back: B already has this content */
        await change(deviceA, (entry) => entry.removeString(fingerprint));
        await change(deviceA, addFingerprint);
        await change(
          deviceB,
          (entry) => deviceB.move(entry, folderOf(deviceB)),
        );
        await receive(deviceB, from: deviceA);

        await change(deviceA, (entry) => entry.removeString(fingerprint));
        await receive(deviceA, from: deviceB);

        expect(textOf(deviceA, fingerprint), isNull);
        expect(entryOf(deviceA).parent, folderOf(deviceA));
      }),
    );

    test(
      'has the date of its last move, even back in the group it came from',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();
        await change(
          deviceB,
          (entry) => deviceB.move(entry, folderOf(deviceB)),
        );
        await change(
          deviceB,
          (entry) => deviceB.move(entry, deviceB.body.rootGroup),
        );
        await change(deviceA, addFingerprint);
        await receive(deviceA, from: deviceB);

        /* A third device which only knows the first move compares this date */
        DateTime? lastMoveOn(KdbxFile device) =>
            entryOf(device).times.locationChanged.get();
        expect(lastMoveOn(deviceA), lastMoveOn(deviceB));
        expect(textOf(deviceA, fingerprint), '43:23:8D');
      }),
    );
  });

  group('the history', () {
    test(
      'never holds a version more recent than the current one',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        await change(deviceB, addFingerprint);
        await change(
          deviceA,
          (entry) => deviceA.move(entry, folderOf(deviceA)),
        );
        await receive(deviceA, from: deviceB);

        final entry = entryOf(deviceA);
        expect(entry.history, isNotEmpty);
        for (final version in entry.history) {
          expect(entry.wasModifiedAfter(version), isTrue);
        }
      }),
    );

    test(
      'holds every version once, the oldest first',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        await change(deviceA, addFingerprint);
        await change(deviceB, changeNotes);
        final sentByA = await testUtil.saveAndRead(deviceA);
        for (var synchronisation = 0; synchronisation < 3; synchronisation++) {
          await receive(deviceB, from: sentByA);
        }
        await receive(deviceA, from: deviceB);

        for (final device in [deviceA, deviceB]) {
          expect(textsInHistory(device, fingerprint), [null, '43:23:8D', null]);
          expect(textsInHistory(device, notes), [null, null, 'changed notes']);
        }
      }),
    );

    test(
      'keeps a change which was not saved yet when a more recent one replaces it',
      () => vault.withFakeClock(() async {
        final (:deviceA, :deviceB) = await createTwoDevices();

        vault.proceedMinutes(1);
        setPassword(entryOf(deviceA), 'not saved');
        await change(deviceB, (entry) => setPassword(entry, 'newer'));
        await receive(deviceA, from: deviceB);

        expect(textOf(deviceA, password), 'newer');
        expect(textsInHistory(deviceA, password), contains('not saved'));
      }),
    );
  });
}
