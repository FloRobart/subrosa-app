import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';

const String _masterPassword = 'correct horse battery staple';

final Uint8List _attachment = utf8.encode('Contenu de la pièce jointe');

KdbxFormat _format() => KdbxFormat(const PointyCastleArgon2());

Credentials _credentials() {
  return Credentials(ProtectedValue.fromString(_masterPassword));
}

/// A KDBX 3.1 file with one attachment: KDBX 3 compresses each attachment on its own,
/// with the gzip patched for the web version (packages/kdbx/SUBROSA_PATCHES.md).
Future<Uint8List> _saveVaultWithAttachment() async {
  final file = _format().create(
    _credentials(),
    'Coffre',
    header: KdbxHeader.createV3(),
  );
  final entry = KdbxEntry.create(file, file.body.rootGroup);
  file.body.rootGroup.addEntry(entry);
  entry.createBinary(
    isProtected: false,
    name: 'note.txt',
    bytes: Uint8List.fromList(_attachment),
  );

  return file.save();
}

Future<Uint8List> _readAttachment(Uint8List vaultBytes) async {
  final file = await _format().read(vaultBytes, _credentials());
  final entry = file.body.rootGroup.entries.single;

  return entry.binaryEntries.single.value.value;
}

void main() {
  tearDown(() => KdbxFormat.dartWebWorkaround = false);

  group('gzip of the web version', () {
    test('keeps the attachments of a KDBX 3 file', () async {
      KdbxFormat.dartWebWorkaround = true;

      final saved = await _saveVaultWithAttachment();

      expect(await _readAttachment(saved), _attachment);
    });

    test('writes attachments that the applications read', () async {
      KdbxFormat.dartWebWorkaround = true;
      final saved = await _saveVaultWithAttachment();

      KdbxFormat.dartWebWorkaround = false;

      expect(await _readAttachment(saved), _attachment);
    });

    test('reads the attachments written by the applications', () async {
      final saved = await _saveVaultWithAttachment();

      KdbxFormat.dartWebWorkaround = true;

      expect(await _readAttachment(saved), _attachment);
    });
  });
}
