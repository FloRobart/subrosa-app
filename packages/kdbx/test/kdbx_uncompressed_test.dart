@Tags(['kdbx3', 'kdbx4'])
library;

import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

void main() {
  final testUtil = TestUtil();

  Future<void> expectUncompressedRoundTrip(KdbxFile file) async {
    file.header.compression = Compression.none;
    testUtil.createEntry(file, file.body.rootGroup, 'user', 'top secret');

    final reloaded = await testUtil.saveAndRead(file);

    expect(reloaded.header.compression, Compression.none);
    final entry = reloaded.body.rootGroup.entries.single;
    expect(entry.getString(KdbxKeyCommon.USER_NAME)!.getText(), 'user');
    expect(entry.getString(KdbxKeyCommon.PASSWORD)!.getText(), 'top secret');
  }

  test('kdbx 4 without compression survives a save and a reload', () async {
    final file = testUtil.createEmptyFile();
    expect(file.header.version, KdbxVersion.V4);
    expect(file.header.compression, Compression.gzip);

    await expectUncompressedRoundTrip(file);
  });

  test('kdbx 3 without compression survives a save and a reload', () async {
    final file = testUtil.kdbxFormat.create(
      Credentials(ProtectedValue.fromString('asdf')),
      'uncompressed',
      header: KdbxHeader.createV3(),
    );
    expect(file.header.version, KdbxVersion.V3_1);

    await expectUncompressedRoundTrip(file);
  });

  test('the compression can be switched back to gzip', () async {
    final file = testUtil.createEmptyFile();
    file.header.compression = Compression.none;
    file.header.compression = Compression.gzip;

    final reloaded = await testUtil.saveAndRead(file);
    expect(reloaded.header.compression, Compression.gzip);
  });
}
