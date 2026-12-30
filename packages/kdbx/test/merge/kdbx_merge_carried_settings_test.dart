import 'package:kdbx/kdbx.dart';
import 'package:kdbx/src/kdbx_object.dart';
import 'package:kdbx/src/kdbx_xml.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

import '../internal/shared_vault.dart';
import '../internal/test_utils.dart';

/// Merge of what other KeePass applications set and SubRosa only carries from one device
/// to another: the Auto-Type settings of an entry, its exclusion from the reports, the
/// tags and the custom data of a group.
void main() {
  const autoType =
      '<AutoType><Enabled>True</Enabled>'
      '<DataTransferObfuscation>0</DataTransferObfuscation>'
      '<DefaultSequence>{PASSWORD}{ENTER}</DefaultSequence>'
      '<Association><Window>Firefox &lt;test>*</Window>'
      '<KeystrokeSequence>{USERNAME}{TAB}{PASSWORD}</KeystrokeSequence>'
      '</Association></AutoType>';
  const otherAutoType =
      '<AutoType><Enabled>False</Enabled>'
      '<DataTransferObfuscation>0</DataTransferObfuscation>'
      '<DefaultSequence/></AutoType>';

  /* What KeePassXC writes in an entry whose settings were never changed */
  const defaultAutoType =
      '<AutoType><Enabled>True</Enabled>'
      '<DataTransferObfuscation>0</DataTransferObfuscation>'
      '<DefaultSequence/></AutoType>';
  const excludedFromReports = '<QualityCheck>False</QualityCheck>';

  const notes = KdbxKey('Notes');

  final testUtil = TestUtil();
  final vault = SharedVault();

  late KdbxFile deviceA;
  late KdbxFile deviceB;

  setUp(vault.resetClock);

  KdbxEntry entryOn(KdbxFile device) =>
      device.body.rootGroup.getAllEntries().single;

  KdbxGroup folderOn(KdbxFile device) => device.body.rootGroup.groups.single;

  /// The element [name] of [object], without its indentation.
  String? settingOf(KdbxObject object, String name) => object.node
      .getElement(name)
      ?.toXmlString()
      .replaceAll(RegExp(r'>\s+<'), '><');

  String? autoTypeOf(KdbxEntry entry) => settingOf(entry, 'AutoType');

  /// Writes the element [xml] in [object] without dating a change of it.
  void writeSetting(KdbxObject object, String xml) {
    final element = XmlDocument.parse(xml).rootElement;
    XmlUtils.removeChildrenByName(object.node, element.localName);
    object.node.children.add(element.copy());
  }

  /// Changes a setting of the entry of [device] like the user of another application.
  Future<void> changeSetting(KdbxFile device, String xml) {
    final entry = entryOn(device);
    return vault.change(
      device,
      () => entry.modify(() => writeSetting(entry, xml)),
    );
  }

  Future<void> changeText(KdbxFile device, KdbxKey key, String text) =>
      vault.change(
        device,
        () => entryOn(device).setString(key, PlainValue(text)),
      );

  /// Two devices with a folder, which holds an entry with [settings].
  Future<void> shareEntryWith(List<String> settings) async {
    final original = testUtil.createEmptyFile();
    final folder = original.createGroup(
      parent: original.body.rootGroup,
      name: 'Banque',
    );
    final entry = testUtil.createEntry(original, folder, 'user', 'password');
    for (final setting in settings) {
      writeSetting(entry, setting);
    }

    [deviceA, deviceB] = await vault.shareWith(2, original);
  }

  test(
    'an entry received for the first time keeps its settings, in its history too',
    () => vault.withFakeClock(() async {
      await shareEntryWith([]);

      vault.proceedMinutes(1);
      final entry = testUtil.createEntry(
        deviceA,
        folderOn(deviceA),
        'new',
        'password',
      );
      writeSetting(entry, autoType);
      writeSetting(entry, excludedFromReports);
      await deviceA.save();
      await vault.change(
        deviceA,
        () => entry.setString(notes, PlainValue('changed notes')),
      );
      await vault.receive(deviceB, from: deviceA);

      final saved = await testUtil.saveAndRead(deviceB);
      final received = saved.body.rootGroup.getAllEntries().findByUuid(
        entry.uuid,
      )!;
      for (final version in [received, received.history.single]) {
        expect(autoTypeOf(version), autoType);
        expect(settingOf(version, 'QualityCheck'), excludedFromReports);
      }
    }),
  );

  test(
    'the settings changed on one device reach the other one',
    () => vault.withFakeClock(() async {
      await shareEntryWith([autoType]);

      await changeSetting(deviceA, otherAutoType);
      await vault.receive(deviceB, from: deviceA);
      expect(autoTypeOf(entryOn(deviceB)), otherAutoType);

      await changeSetting(deviceA, defaultAutoType);
      await vault.receive(deviceB, from: deviceA);
      expect(autoTypeOf(entryOn(deviceB)), anyOf(isNull, defaultAutoType));
    }),
  );

  test(
    'the settings changed on one device are kept along with what the other one changed '
    'later, whatever the indentation',
    () => vault.withFakeClock(() async {
      await shareEntryWith([autoType]);

      await changeSetting(deviceA, otherAutoType);

      /* KeePassXC indents again the settings it did not change */
      final entryOnB = entryOn(deviceB);
      final indentedAutoType = XmlDocument.parse(
        autoType,
      ).toXmlString(pretty: true, level: 5);
      await vault.change(deviceB, () {
        entryOnB.setString(notes, PlainValue('changed notes'));
        writeSetting(entryOnB, indentedAutoType.trim());
      });
      await vault.receive(deviceB, from: deviceA);
      await vault.receive(deviceA, from: deviceB);

      for (final device in [deviceA, deviceB]) {
        expect(autoTypeOf(entryOn(device)), otherAutoType);
        expect(entryOn(device).getString(notes)?.getText(), 'changed notes');
      }
    }),
  );

  test(
    'the default settings written by another application are not a change',
    () => vault.withFakeClock(() async {
      await shareEntryWith([]);

      /* The same version under two dates, see the merge of the entries */
      final entryOnB = entryOn(deviceB);
      vault.proceedMinutes(1);
      writeSetting(entryOnB, defaultAutoType);
      entryOnB.times.lastModificationTime.set(vault.now);
      await deviceB.save();
      await vault.receive(deviceB, from: deviceA);

      expect(entryOnB.history, isEmpty);
      expect(entryOnB.times.lastModificationTime.get(), SharedVault.start);
    }),
  );

  /* Until patch 20, a device left the settings out of the entries it received */
  group('settings that a previous version of SubRosa lost on one device', () {
    setUp(
      () => vault.withFakeClock(() async {
        await shareEntryWith([autoType, excludedFromReports]);

        final entry = entryOn(deviceB);
        XmlUtils.removeChildrenByName(entry.node, 'AutoType');
        XmlUtils.removeChildrenByName(entry.node, 'QualityCheck');
      }),
    );

    void expectSettingsOn(KdbxFile device) {
      final entry = entryOn(device);
      expect(autoTypeOf(entry), autoType);
      expect(settingOf(entry, 'QualityCheck'), excludedFromReports);
    }

    test(
      'come back from the other one, without another version of the entry',
      () => vault.withFakeClock(() async {
        final entry = entryOn(deviceB);
        final modificationTime = entry.times.lastModificationTime.get();
        await vault.receive(deviceB, from: deviceA);

        expectSettingsOn(await testUtil.saveAndRead(deviceB));
        expect(entry.times.lastModificationTime.get(), modificationTime);
        expect(entry.history, isEmpty);
      }),
    );

    test(
      'are not lost on the other one too when the entry changes',
      () => vault.withFakeClock(() async {
        await changeText(deviceB, notes, 'changed notes');
        final sentByB = await testUtil.saveAndRead(deviceB);
        await vault.receive(deviceA, from: sentByB);
        await vault.receive(deviceB, from: deviceA);

        for (final device in [deviceA, deviceB]) {
          expectSettingsOn(device);
          expect(entryOn(device).getString(notes)?.getText(), 'changed notes');
        }
      }),
    );

    test(
      'can be removed again once they are back',
      () => vault.withFakeClock(() async {
        await vault.receive(deviceB, from: deviceA);
        await changeSetting(deviceB, defaultAutoType);
        await vault.receive(deviceA, from: deviceB);

        final onA = autoTypeOf(entryOn(deviceA));
        expect(onA, anyOf(isNull, defaultAutoType));
      }),
    );
  });

  group('the tags and the custom data of a group', () {
    const tags = '<Tags>personal;bank</Tags>';
    const customData =
        '<CustomData><Item><Key>BrowserOmitWww</Key><Value>true</Value></Item>'
        '</CustomData>';

    void expectSettingsOf(KdbxGroup group) {
      expect(settingOf(group, 'Tags'), tags);
      expect(settingOf(group, 'CustomData'), customData);
    }

    test(
      'follow the group on a device which receives it for the first time',
      () => vault.withFakeClock(() async {
        await shareEntryWith([]);

        late final KdbxGroup folder;
        await vault.change(deviceA, () {
          folder = deviceA.createGroup(parent: folderOn(deviceA), name: 'New');
          writeSetting(folder, tags);
          writeSetting(folder, customData);
        });
        await vault.receive(deviceB, from: deviceA);

        final saved = await testUtil.saveAndRead(deviceB);
        final received = saved.findGroupByUuid(folder.uuid);
        expectSettingsOf(received);
        expect(
          received.times.lastModificationTime.get(),
          folder.times.lastModificationTime.get(),
        );
      }),
    );

    test(
      'are not lost when a device which does not have them renames the group',
      () => vault.withFakeClock(() async {
        await shareEntryWith([]);
        writeSetting(folderOn(deviceA), tags);
        writeSetting(folderOn(deviceA), customData);

        await vault.change(
          deviceB,
          () => folderOn(deviceB).name.set('Finances'),
        );
        await vault.receive(deviceA, from: deviceB);
        await vault.receive(deviceB, from: deviceA);

        for (final device in [deviceA, deviceB]) {
          expectSettingsOf(folderOn(device));
          expect(folderOn(device).name.get(), 'Finances');
        }
      }),
    );
  });
}
