@Tags(['kdbx3', 'kdbx4'])
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:kdbx/src/kdbx_header.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

/// An [Argon2] which fails as soon as a key is derived with it: proves that
/// a file is refused before the key derivation starts.
class _ExplodingArgon2 extends Argon2 {
  const _ExplodingArgon2();

  @override
  bool get isFfi => false;

  @override
  bool get isImplemented => true;

  @override
  Uint8List argon2(Argon2Arguments args) =>
      throw StateError('argon2 must not be called');

  @override
  Future<Uint8List> argon2Async(Argon2Arguments args) =>
      throw StateError('argon2 must not be called');
}

/// The Twofish cipher uuid AD68F29F-576F-4BB9-A36A-D47AF965346C.
final _twofishCipherId = Uint8List.fromList([
  0xAD, 0x68, 0xF2, 0x9F, 0x57, 0x6F, 0x4B, 0xB9, //
  0xA3, 0x6A, 0xD4, 0x7A, 0xF9, 0x65, 0x34, 0x6C,
]);

/// [fileBytes] with the cipher of its header replaced by [cipherId].
/// The payload is kept as is: it is never reached.
Uint8List _withCipherId(Uint8List fileBytes, Uint8List cipherId) {
  final header = KdbxHeader.read(ReaderHelper(fileBytes));
  header.fields[HeaderFields.CipherID] = HeaderField(
    HeaderFields.CipherID,
    cipherId,
  );

  final writer = WriterHelper();
  header.write(writer);
  return Uint8List.fromList([
    ...writer.output.toBytes(),
    ...fileBytes.sublist(header.endPos!),
  ]);
}

void main() {
  TestUtil.setupLogging();

  final noArgon2Format = KdbxFormat(const _ExplodingArgon2());
  final credentials = Credentials(ProtectedValue.fromString('asdf'));

  Future<Uint8List> readKdbx4Fixture() =>
      File('test/kdbx4_keeweb.kdbx').readAsBytes();

  Future<Uint8List> readKdbx3Fixture() =>
      File('test/FooBar.kdbx').readAsBytes();

  group('Cipher.twofish', () {
    test('maps to the KeePass uuid', () {
      final uuid = CryptoConsts.CIPHER_IDS[Cipher.twofish]!;
      expect(uuid.toBytes(), _twofishCipherId);
      expect(CryptoConsts.cipherFromBytes(_twofishCipherId), Cipher.twofish);
    });

    test('is not implemented, unlike AES and ChaCha20', () {
      expect(Cipher.twofish.isImplemented, isFalse);
      expect(Cipher.aes.isImplemented, isTrue);
      expect(Cipher.chaCha20.isImplemented, isTrue);
    });
  });

  group('reading a Twofish file', () {
    test('kdbx 4 is refused before the key derivation', () async {
      final bytes = _withCipherId(await readKdbx4Fixture(), _twofishCipherId);

      await expectLater(
        noArgon2Format.read(bytes, credentials),
        throwsA(
          isA<KdbxUnsupportedException>().having(
            (e) => e.hint,
            'hint',
            contains('Twofish'),
          ),
        ),
      );
    });

    test(
      'kdbx 3 is refused with a clear error, not a wrong password',
      () async {
        final bytes = _withCipherId(await readKdbx3Fixture(), _twofishCipherId);

        await expectLater(
          noArgon2Format.read(bytes, credentials),
          throwsA(
            isA<KdbxUnsupportedException>().having(
              (e) => e.hint,
              'hint',
              contains('Twofish'),
            ),
          ),
        );
      },
    );
  });

  group('reading a file with an unknown cipher', () {
    final unknownCipherId = Uint8List.fromList(List.generate(16, (i) => i));

    test('kdbx 4 is refused before the key derivation', () async {
      final bytes = _withCipherId(await readKdbx4Fixture(), unknownCipherId);

      await expectLater(
        noArgon2Format.read(bytes, credentials),
        throwsA(isA<KdbxUnsupportedException>()),
      );
    });

    test('kdbx 3 is refused with a kdbx exception', () async {
      final bytes = _withCipherId(await readKdbx3Fixture(), unknownCipherId);

      await expectLater(
        noArgon2Format.read(bytes, credentials),
        throwsA(isA<KdbxException>()),
      );
    });
  });

  group('header cipher', () {
    test('kdbx 3 refuses another cipher than AES, in release too', () {
      final header = KdbxHeader.createV3();
      header.fields[HeaderFields.CipherID] = HeaderField(
        HeaderFields.CipherID,
        CryptoConsts.CIPHER_IDS[Cipher.chaCha20]!.toBytes(),
      );

      expect(() => header.cipher, throwsA(isA<KdbxUnsupportedException>()));
    });

    test('cannot be set to a cipher which cannot be written', () {
      final header = KdbxHeader.createV4();

      expect(
        () => header.cipher = Cipher.twofish,
        throwsA(isA<KdbxUnsupportedException>()),
      );
      expect(header.cipher, Cipher.aes);
    });

    test('still switches between AES and ChaCha20', () {
      final header = KdbxHeader.createV4();
      header.cipher = Cipher.chaCha20;
      expect(header.cipher, Cipher.chaCha20);
      header.cipher = Cipher.aes;
      expect(header.cipher, Cipher.aes);
    });
  });
}
