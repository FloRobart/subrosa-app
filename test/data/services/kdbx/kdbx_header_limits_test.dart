import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_header_limits.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';
import 'package:subrosa_app/utils/argon2_cost_limit.dart';

import '../../../helpers/test_container.dart';

void main() {
  const masterPassword = 'correct horse battery staple';
  late KdbxService service;

  setUp(() {
    service = createTestKdbxService();
  });

  /// The bytes of a saved empty vault, with small key derivation parameters.
  Future<Uint8List> saveSmallVault() async {
    final file = service.create(
      databaseName: 'Test',
      credentials: KdbxService.buildCredentials(masterPassword),
      security: fastSecurity,
    );

    return service.save(file);
  }

  const mebibyte = 1024 * 1024;

  /// The outer header of [bytes], rewritten with other Argon2 parameters: no key is
  /// derived here, so the memory can be as large as a crafted file would announce.
  Uint8List headerWithArgon2(
    Uint8List bytes, {
    required int memoryBytes,
    int iterations = 1,
    int parallelism = 1,
  }) {
    final header = KdbxHeader.read(ReaderHelper(bytes));
    header.writeKdfParameters(
      VarDictionary([
        KdfField.uuid.item(
          KeyEncrypterKdf.kdfUuidForType(KdfType.Argon2id).toBytes(),
        ),
        KdfField.salt.item(ByteUtils.randomBytes(Consts.DefaultKdfSaltLength)),
        KdfField.parallelism.item(parallelism),
        KdfField.iterations.item(iterations),
        KdfField.memory.item(memoryBytes),
        KdfField.version.item(Consts.DefaultKdfVersion),
      ]),
    );
    final writer = WriterHelper();
    header.write(writer);

    return writer.output.toBytes();
  }

  group('KdbxHeaderLimits', () {
    test('accepts a file within the limits', () async {
      final bytes = await saveSmallVault();

      for (final withinLimits in [
        bytes,
        headerWithArgon2(bytes, memoryBytes: 512 * mebibyte, iterations: 100),
        headerWithArgon2(
          bytes,
          memoryBytes: Constantes.maxKdfMemoryMebibytes * mebibyte,
          iterations: maxArgon2IterationsForMebibytes(
            Constantes.maxKdfMemoryMebibytes,
          ),
        ),
      ]) {
        expect(() => KdbxHeaderLimits.check(withinLimits), returnsNormally);
      }
    });

    /* KeePassDX writes such files: refused while the iterations had a limit of their own */
    test('accepts many iterations with a moderate memory', () async {
      final bytes = await saveSmallVault();

      expect(
        () => KdbxHeaderLimits.check(
          headerWithArgon2(bytes, memoryBytes: 64 * mebibyte, iterations: 125),
        ),
        returnsNormally,
      );
      expect(
        () => KdbxHeaderLimits.check(
          headerWithArgon2(
            bytes,
            memoryBytes: 64 * mebibyte,
            iterations: maxArgon2IterationsForMebibytes(64),
          ),
        ),
        returnsNormally,
      );
    });

    test('refuses a header asking for more memory than allowed', () async {
      final bytes = await saveSmallVault();

      expect(
        () => KdbxHeaderLimits.check(
          headerWithArgon2(
            bytes,
            memoryBytes: (Constantes.maxKdfMemoryMebibytes + 1) * mebibyte,
          ),
        ),
        throwsA(isA<KdbxUnsafeHeaderException>()),
      );
    });

    test(
      'refuses a header whose memory times iterations is above the limit',
      () async {
        final bytes = await saveSmallVault();

        for (final crafted in [
          headerWithArgon2(bytes, memoryBytes: 512 * mebibyte, iterations: 101),
          headerWithArgon2(
            bytes,
            memoryBytes: Constantes.maxKdfMemoryMebibytes * mebibyte,
            iterations: 51,
          ),
          headerWithArgon2(
            bytes,
            memoryBytes: 64 * mebibyte,
            iterations: maxArgon2IterationsForMebibytes(64) + 1,
          ),

          /* The limit is computed without multiplying the iterations: no overflow */
          headerWithArgon2(
            bytes,
            memoryBytes: 8 * mebibyte,
            iterations: 1 << 62,
          ),
        ]) {
          expect(
            () => KdbxHeaderLimits.check(crafted),
            throwsA(isA<KdbxUnsafeHeaderException>()),
          );
        }
      },
    );

    /* A UInt64 above 2^63 reads as a negative Dart integer, which the native Argon2
       library would receive as an enormous 32-bit unsigned value */
    test('refuses negative or zero parameters', () async {
      final bytes = await saveSmallVault();

      for (final crafted in [
        headerWithArgon2(bytes, memoryBytes: 8 * mebibyte, iterations: -1),
        headerWithArgon2(bytes, memoryBytes: 8 * mebibyte, iterations: 0),
        headerWithArgon2(bytes, memoryBytes: -mebibyte),
        headerWithArgon2(bytes, memoryBytes: 8 * mebibyte, parallelism: 0),
      ]) {
        expect(
          () => KdbxHeaderLimits.check(crafted),
          throwsA(isA<KdbxUnsafeHeaderException>()),
        );
      }
    });

    test('leaves an unreadable file to the full reader', () {
      expect(
        () => KdbxHeaderLimits.check(Uint8List.fromList([1, 2, 3])),
        returnsNormally,
      );
    });

    test('the service refuses such a file before deriving any key', () async {
      final bytes = await saveSmallVault();
      final crafted = headerWithArgon2(bytes, memoryBytes: 4096 * mebibyte);

      await expectLater(
        service.open(crafted, KdbxService.buildCredentials(masterPassword)),
        throwsA(isA<KdbxUnsafeHeaderException>()),
      );
    });
  });
}
