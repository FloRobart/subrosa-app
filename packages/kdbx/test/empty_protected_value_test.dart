import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

/// A protected string stays protected when it is empty (SubRosa patch), like in
/// the other KeePass applications: a PIN to fill in later must not end up shown
/// in clear.
void main() {
  final testUtil = TestUtil();
  final pinKey = KdbxKey('PIN');
  final isEmptyProtectedValue = isA<ProtectedValue>().having(
    (value) => value.getText(),
    'text',
    isEmpty,
  );

  /* Each version of the format encrypts the protected values with its own cipher */
  final createHeaderByVersion = {
    'KDBX 3': KdbxHeader.createV3,
    'KDBX 4': KdbxHeader.createV4,
  };

  for (final MapEntry(key: version, value: createHeader)
      in createHeaderByVersion.entries) {
    test('$version: an empty string stays protected after a save', () async {
      final file = testUtil.kdbxFormat.create(
        Credentials(ProtectedValue.fromString('asdf')),
        'example',
        header: createHeader(),
      );
      final entry = testUtil.createEntry(file, file.body.rootGroup, 'user', '');
      entry.setString(pinKey, ProtectedValue.fromString(''));

      /* The protection was lost by the reading, then in the file by the next save */
      final readFile = await testUtil.saveAndRead(file);
      final savedFile = await testUtil.saveAndRead(readFile);

      final savedEntry = savedFile.body.rootGroup.entries.single;
      expect(savedEntry.getString(pinKey), isEmptyProtectedValue);
      expect(
        savedEntry.getString(KdbxKeyCommon.PASSWORD),
        isEmptyProtectedValue,
      );
    });
  }
}
