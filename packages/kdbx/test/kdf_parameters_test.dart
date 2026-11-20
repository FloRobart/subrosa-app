import 'dart:typed_data';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

/// An Argon2 implementation which only counts its calls: the parameters of a
/// crafted header must be refused before any derivation starts.
class _CountingArgon2 extends Argon2 {
  int calls = 0;

  @override
  bool get isFfi => false;

  @override
  bool get isImplemented => true;

  @override
  Uint8List argon2(Argon2Arguments args) {
    calls++;
    return Uint8List(32);
  }

  @override
  Future<Uint8List> argon2Async(Argon2Arguments args) async => argon2(args);
}

/// The type code of [key] in the raw bytes of a KDF dictionary, null when the
/// key is missing.
int? _typeCodeOf(Uint8List rawDictionary, String key) {
  final reader = ReaderHelper(rawDictionary);
  reader.readUint16();

  while (true) {
    final typeCode = reader.readUint8();
    if (typeCode == 0) {
      return null;
    }

    final itemKey = reader.readString(reader.readUint32());
    reader.readBytes(reader.readInt32());
    if (itemKey == key) {
      return typeCode;
    }
  }
}

/// Validation of the key derivation parameters read from a header, and the
/// type of the AES-KDF rounds (SubRosa patches).
void main() {
  final testUtil = TestUtil();

  VarDictionary argon2Parameters({
    int memoryBytes = 1024 * 1024,
    int iterations = 2,
    int parallelism = 1,
  }) {
    return VarDictionary([
      KdfField.uuid.item(
        KeyEncrypterKdf.kdfUuidForType(KdfType.Argon2id).toBytes(),
      ),
      KdfField.salt.item(Uint8List(32)),
      KdfField.parallelism.item(parallelism),
      KdfField.iterations.item(iterations),
      KdfField.memory.item(memoryBytes),
      KdfField.version.item(0x13),
    ]);
  }

  Future<void> expectRefused(VarDictionary parameters) async {
    final argon2 = _CountingArgon2();

    await expectLater(
      KeyEncrypterKdf(argon2).encrypt(Uint8List(32), parameters),
      throwsA(isA<KdbxCorruptedFileException>()),
    );
    expect(argon2.calls, 0);
  }

  group('Argon2 parameters of a header', () {
    test('accepts usual parameters', () async {
      final argon2 = _CountingArgon2();

      await KeyEncrypterKdf(argon2).encrypt(Uint8List(32), argon2Parameters());

      expect(argon2.calls, 1);
    });

    test('refuses a negative iteration count (a UInt64 above 2^63)', () {
      return expectRefused(argon2Parameters(iterations: -1));
    });

    test('refuses an iteration count beyond 32 bits', () {
      return expectRefused(argon2Parameters(iterations: 1 << 32));
    });

    test('refuses a negative or tiny memory', () async {
      await expectRefused(argon2Parameters(memoryBytes: -1024));
      await expectRefused(argon2Parameters(memoryBytes: 4 * 1024));
    });

    test('refuses a parallelism of zero', () {
      return expectRefused(argon2Parameters(parallelism: 0));
    });
  });

  group('AES-KDF rounds', () {
    test('are written as a UInt64, like KeePass does', () {
      final dictionary = VarDictionary([KdfField.rounds.item(60000)]);

      expect(_typeCodeOf(dictionary.write(), 'R'), ValueType.typeUInt64.code);
    });

    test('stored as an Int64 by an earlier version are still read, then '
        'rewritten as a UInt64 at the next save', () {
      final file = testUtil.createEmptyFile();
      file.header.writeKdfParameters(
        VarDictionary([
          KdfField.uuid.item(
            KeyEncrypterKdf.kdfUuidForType(KdfType.Aes).toBytes(),
          ),
          KdfField.salt.item(Uint8List(32)),
          VarDictionaryItem<int>('R', ValueType.typeInt64, 1000),
        ]),
      );
      expect(KdfField.rounds.read(file.header.readKdfParameters), 1000);

      file.header.generateSalts();

      final rawParameters =
          file.header.fields[HeaderFields.KdfParameters]!.bytes;
      expect(_typeCodeOf(rawParameters, 'R'), ValueType.typeUInt64.code);
      expect(KdfField.rounds.read(file.header.readKdfParameters), 1000);
    });

    test('refuses negative rounds', () async {
      final parameters = VarDictionary([
        KdfField.uuid.item(
          KeyEncrypterKdf.kdfUuidForType(KdfType.Aes).toBytes(),
        ),
        KdfField.salt.item(Uint8List(32)),
        KdfField.rounds.item(-1),
      ]);

      await expectLater(
        KeyEncrypterKdf(_CountingArgon2()).encrypt(Uint8List(32), parameters),
        throwsA(isA<KdbxCorruptedFileException>()),
      );
    });
  });
}
