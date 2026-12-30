import 'dart:typed_data';

import 'package:kdbx/kdbx.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

/// The names of the strings and of the attachments of an entry are case
/// sensitive (SubRosa patch), like in the other KeePass applications.
void main() {
  final testUtil = TestUtil();

  late KdbxFile file;
  late KdbxEntry entry;

  setUp(() {
    file = testUtil.createEmptyFile();
    entry = testUtil.createEntry(file, file.body.rootGroup, 'user', 'secret');
  });

  /// Saves the file and returns its only entry, as another device reads it.
  Future<KdbxEntry> saveAndReadEntry() async {
    final savedFile = await testUtil.saveAndRead(file);

    return savedFile.body.rootGroup.entries.single;
  }

  group('Names which only differ by their case', () {
    test('are two strings, both kept by a save', () async {
      entry.setString(KdbxKey('Code (Card)'), PlainValue('1234'));
      entry.setString(
        KdbxKey('Code (card)'),
        ProtectedValue.fromString('5678'),
      );

      final savedEntry = await saveAndReadEntry();

      expect(savedEntry.getString(KdbxKey('Code (Card)'))!.getText(), '1234');
      expect(savedEntry.getString(KdbxKey('Code (card)'))!.getText(), '5678');
    });

    test('never replace a standard string', () async {
      entry.setString(KdbxKey('password'), PlainValue('custom'));

      final savedEntry = await saveAndReadEntry();

      expect(savedEntry.getString(KdbxKeyCommon.PASSWORD)!.getText(), 'secret');
      expect(savedEntry.getString(KdbxKey('password'))!.getText(), 'custom');
    });

    test('are two attachments, both kept by a save', () async {
      final contents = {
        'Photo.jpg': [1],
        'photo.jpg': [2],
      };
      for (final MapEntry(key: name, value: bytes) in contents.entries) {
        entry.createBinary(
          isProtected: false,
          name: name,
          bytes: Uint8List.fromList(bytes),
        );
      }

      final savedEntry = await saveAndReadEntry();

      expect({
        for (final binary in savedEntry.binaryEntries)
          binary.key.key: binary.value.value,
      }, contents);
    });
  });
}
