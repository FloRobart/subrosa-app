@Tags(['kdbx3'])
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

void main() {
  final testUtil = TestUtil();

  Future<Uint8List> readFixture() =>
      File('test/keepass2test.kdbx').readAsBytes();

  test('the fixture stores a header hash in its meta', () async {
    final file = await testUtil.readKdbxFileBytes(await readFixture());
    expect(file.body.meta.headerHash.get(), isNotNull);
  });

  test('a kdbx 3 file whose header was tampered with is refused', () async {
    final original = await readFixture();
    final header = KdbxHeader.read(ReaderHelper(original));

    // The last byte of the header belongs to the data of the EndOfHeader
    // field: nothing but the header hash depends on it, so the file would
    // otherwise open normally.
    final tampered = Uint8List.fromList(original);
    tampered[header.endPos! - 1] ^= 0xff;

    await expectLater(
      testUtil.readKdbxFileBytes(tampered),
      throwsA(isA<KdbxCorruptedFileException>()),
    );
  });

  test('a kdbx 3 file saved by this package stores a matching hash', () async {
    final file = await testUtil.readKdbxFileBytes(await readFixture());
    testUtil.createEntry(file, file.body.rootGroup, 'user', 'secret');

    final reloaded = await testUtil.saveAndRead(file);
    expect(reloaded.header.version, KdbxVersion.V3_1);
    expect(reloaded.body.meta.headerHash.get(), isNotNull);
  });
}
