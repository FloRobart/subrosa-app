import 'dart:convert';
import 'dart:typed_data';

import 'package:convert/convert.dart' as convert;
import 'package:kdbx/kdbx.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

/// Nothing which may end up in a log (`toString`) prints a secret or a fast
/// hash of it.
void main() {
  final testUtil = TestUtil();

  const secret = 'correct horse battery staple';

  test('ProtectedValue does not print its value nor its hash', () {
    final value = ProtectedValue.fromString(secret);

    final printed = value.toString();

    expect(printed, 'ProtectedValue{***}');
    expect(printed, isNot(contains(base64.encode(value.hash))));
  });

  test('PlainValue does not print its text', () {
    expect(PlainValue(secret).toString(), isNot(contains(secret)));
  });

  test('credentials do not print their key material', () {
    final hash = Uint8List.fromList(List.generate(32, (i) => 0xA0 + i));
    final password = ProtectedValue.fromString(secret);
    final keyFileBytes = Uint8List.fromList(List.generate(32, (i) => 0x50 + i));

    final printedCredentials = [
      Credentials.fromHash(hash).toString(),
      Credentials(password).toString(),
      Credentials.composite(password, keyFileBytes).toString(),
      PasswordCredentials(password).toString(),
      KeyFileCredentials.fromBytes(keyFileBytes).toString(),
      TransformedKeyCredentials(
        transformedKey: hash,
        kdfFingerprint: 'fingerprint',
      ).toString(),
    ];

    for (final printed in printedCredentials) {
      expect(printed, isNot(contains(secret)), reason: printed);
      expect(printed, isNot(contains(base64.encode(hash))), reason: printed);
      expect(
        printed,
        isNot(contains(convert.hex.encode(hash))),
        reason: printed,
      );
      expect(
        printed,
        isNot(contains(base64.encode(keyFileBytes))),
        reason: printed,
      );
      expect(
        printed,
        isNot(contains(convert.hex.encode(keyFileBytes))),
        reason: printed,
      );
    }
  });

  test('an entry with protected title and user name does not print them', () {
    final file = testUtil.createEmptyFile();
    final entry = KdbxEntry.create(file, file.body.rootGroup);
    file.body.rootGroup.addEntry(entry);
    entry.setString(KdbxKeyCommon.TITLE, ProtectedValue.fromString(secret));
    entry.setString(KdbxKeyCommon.USER_NAME, ProtectedValue.fromString(secret));
    entry.setString(KdbxKeyCommon.PASSWORD, ProtectedValue.fromString(secret));

    expect(entry.toString(), isNot(contains(secret)));
  });
}
