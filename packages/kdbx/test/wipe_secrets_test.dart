@Tags(['kdbx4'])
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:kdbx/kdbx.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

/// Memory wiping: once a vault is locked, nothing readable must stay behind
/// in the objects of the file.
void main() {
  final testUtil = TestUtil();

  Uint8List sequenceBytes(int length) =>
      Uint8List.fromList(List.generate(length, (i) => i + 1));

  final allZeros = everyElement(0);

  group('ProtectedValue.wipe', () {
    test('reads as empty afterwards', () {
      final value = ProtectedValue.fromString('hunter2');
      expect(value.isWiped, isFalse);

      value.wipe();

      expect(value.isWiped, isTrue);
      expect(value.getText(), '');
      expect(value.binaryValue, isEmpty);
    });

    test('also wipes a binary value', () {
      final value = ProtectedValue.fromBinary(sequenceBytes(32));

      value.wipe();

      expect(value.binaryValue, isEmpty);
    });

    test('can be called twice', () {
      final value = ProtectedValue.fromString('hunter2');
      value.wipe();
      value.wipe();
      expect(value.getText(), '');
    });
  });

  group('Credentials.wipe', () {
    test('HashCredentials zeroes its hash and refuses to be used', () {
      final hash = sequenceBytes(32);
      final credentials = Credentials.fromHash(hash);

      credentials.wipe();

      expect(hash, allZeros);
      expect((credentials as HashCredentials).hash, allZeros);
      expect(credentials.getHash, throwsStateError);
    });

    test('KeyFileComposite wipes the password and the key file', () {
      final password = ProtectedValue.fromString('hunter2');
      final keyFile = sequenceBytes(32);
      final credentials = Credentials.composite(password, keyFile);
      final composite = credentials as KeyFileComposite;
      expect(composite.keyFile!.getBinary(), isNotEmpty);

      credentials.wipe();

      expect(password.getText(), '');
      expect(composite.keyFile!.getBinary(), isEmpty);
      expect(credentials.getHash, throwsStateError);
    });

    test('a password only composite can be wiped too', () {
      final password = ProtectedValue.fromString('hunter2');
      final credentials = Credentials(password);

      credentials.wipe();

      expect(password.getText(), '');
    });

    test('TransformedKeyCredentials zeroes its key', () {
      final key = sequenceBytes(32);
      final credentials = TransformedKeyCredentials(
        transformedKey: key,
        kdfFingerprint: 'fingerprint',
      );

      credentials.wipe();

      expect(key, allZeros);
      expect(credentials.isWiped, isTrue);
    });

    test('a wiped transformed key is refused when opening a file', () async {
      final file = testUtil.createEmptyFile();
      final bytes = await file.save();
      final credentials = file.transformedKeyCredentials!;
      credentials.wipe();

      await expectLater(
        testUtil.readKdbxFileBytes(bytes, credentials: credentials),
        throwsStateError,
      );
    });

    test('PasswordCredentials and KeyFileCredentials wipe their value', () {
      final password = ProtectedValue.fromString('hunter2');
      PasswordCredentials(password).wipe();
      expect(password.getText(), '');

      final keyFile = KeyFileCredentials.random();
      keyFile.wipe();
      expect(keyFile.getBinary(), isEmpty);
    });
  });

  group('KdbxFile.dispose', () {
    test('forgets the derived key', () async {
      final file = testUtil.createEmptyFile();
      await file.save();
      expect(file.transformedKeyCredentials, isNotNull);

      file.dispose();

      expect(file.transformedKeyCredentials, isNull);
    });

    test('does not zero a key exported before', () async {
      final file = testUtil.createEmptyFile();
      await file.save();
      final exported = file.transformedKeyCredentials!;

      file.dispose();

      expect(exported.transformedKey, isNot(allZeros));
    });

    test('does not zero the credentials the file was opened with', () async {
      final file = testUtil.createEmptyFile();
      final bytes = await file.save();
      final credentials = file.transformedKeyCredentials!;
      final reopened = await testUtil.readKdbxFileBytes(
        bytes,
        credentials: credentials,
      );

      reopened.dispose();

      expect(credentials.transformedKey, isNot(allZeros));
    });

    test('keeps the protected values, which a merge may share', () async {
      final file = testUtil.createEmptyFile();
      final entry = testUtil.createEntry(
        file,
        file.body.rootGroup,
        'user',
        'secret',
      );

      file.dispose();

      expect(entry.getString(KdbxKeyCommon.PASSWORD)!.getText(), 'secret');
    });
  });

  group('KdbxFile.wipeSecrets', () {
    /// A file with an entry which has a password, a history entry with
    /// another password, and an attachment.
    Future<({KdbxFile file, KdbxEntry entry, Uint8List hash})>
    createFileWithSecrets() async {
      final hash = sequenceBytes(32);
      final file = testUtil.kdbxFormat.create(
        Credentials.fromHash(hash),
        'wipe test',
      );
      final entry = testUtil.createEntry(
        file,
        file.body.rootGroup,
        'user',
        'old secret',
      );
      entry.createBinary(
        isProtected: false,
        name: 'attachment.txt',
        bytes: utf8.encode('attachment content'),
      );
      await file.save();
      // the first modification after a save pushes a history entry.
      entry.setString(
        KdbxKeyCommon.PASSWORD,
        ProtectedValue.fromString('new secret'),
      );
      expect(entry.history, hasLength(1));
      return (file: file, entry: entry, hash: hash);
    }

    test('the password of an entry reads empty and the credentials hash is '
        'all zeros', () async {
      final created = await createFileWithSecrets();

      created.file.wipeSecrets();

      final entry = created.entry;
      expect(entry.getString(KdbxKeyCommon.PASSWORD)!.getText(), '');
      expect(created.hash, allZeros);
      expect((created.file.credentials as HashCredentials).hash, allZeros);
      expect(created.file.isWiped, isTrue);
    });

    test('wipes the history entries and the binaries too', () async {
      final created = await createFileWithSecrets();
      final binary = created.entry.binaryEntries.single.value;
      expect(binary.value, isNot(allZeros));

      created.file.wipeSecrets();

      final historyEntry = created.entry.history.single;
      expect(historyEntry.getString(KdbxKeyCommon.PASSWORD)!.getText(), '');
      expect(binary.value, allZeros);
      expect(historyEntry.binaryEntries.single.value.value, allZeros);
    });

    test('works on a file read from bytes', () async {
      final created = await createFileWithSecrets();
      final reloaded = await testUtil.saveAndRead(created.file);
      final entry = reloaded.body.rootGroup.entries.single;
      expect(entry.getString(KdbxKeyCommon.PASSWORD)!.getText(), 'new secret');
      expect(reloaded.transformedKeyCredentials, isNotNull);

      reloaded.wipeSecrets();

      expect(entry.getString(KdbxKeyCommon.PASSWORD)!.getText(), '');
      expect(
        entry.history.single.getString(KdbxKeyCommon.PASSWORD)!.getText(),
        '',
      );
      expect(entry.binaryEntries.single.value.value, allZeros);
      expect(reloaded.transformedKeyCredentials, isNull);
    });

    test('wipes a composite password', () async {
      final password = ProtectedValue.fromString('master');
      final file = testUtil.kdbxFormat.create(Credentials(password), 'wipe');

      file.wipeSecrets();

      expect(password.getText(), '');
      expect(file.credentials.getHash, throwsStateError);
    });

    test('a wiped file refuses to be saved', () async {
      final created = await createFileWithSecrets();

      created.file.wipeSecrets();

      await expectLater(created.file.save(), throwsStateError);
    });
  });
}
