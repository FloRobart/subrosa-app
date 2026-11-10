import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_header_limits.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';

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

  /// The outer header of [bytes], rewritten with other Argon2 parameters: no key is
  /// derived here, so the memory can be as large as a crafted file would announce.
  Uint8List headerWithArgon2(Uint8List bytes, {required int memoryMebibytes, int iterations = 1}) {
    final header = KdbxHeader.read(ReaderHelper(bytes));
    header.writeKdfParameters(
      VarDictionary([
        KdfField.uuid.item(KeyEncrypterKdf.kdfUuidForType(KdfType.Argon2id).toBytes()),
        KdfField.salt.item(ByteUtils.randomBytes(Consts.DefaultKdfSaltLength)),
        KdfField.parallelism.item(1),
        KdfField.iterations.item(iterations),
        KdfField.memory.item(memoryMebibytes * 1024 * 1024),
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

      expect(() => KdbxHeaderLimits.check(bytes), returnsNormally);
      expect(
        () => KdbxHeaderLimits.check(
          headerWithArgon2(bytes, memoryMebibytes: Constantes.maxKdfMemoryMebibytes),
        ),
        returnsNormally,
      );
    });

    test('refuses a header asking for more memory or iterations than allowed', () async {
      final bytes = await saveSmallVault();

      expect(
        () => KdbxHeaderLimits.check(
          headerWithArgon2(bytes, memoryMebibytes: Constantes.maxKdfMemoryMebibytes + 1),
        ),
        throwsA(isA<KdbxUnsafeHeaderException>()),
      );
      expect(
        () => KdbxHeaderLimits.check(
          headerWithArgon2(bytes, memoryMebibytes: 8, iterations: Constantes.maxKdfIterations + 1),
        ),
        throwsA(isA<KdbxUnsafeHeaderException>()),
      );
    });

    test('leaves an unreadable file to the full reader', () {
      expect(() => KdbxHeaderLimits.check(Uint8List.fromList([1, 2, 3])), returnsNormally);
    });

    test('the service refuses such a file before deriving any key', () async {
      final bytes = await saveSmallVault();
      final crafted = headerWithArgon2(bytes, memoryMebibytes: 4096);

      await expectLater(
        service.open(crafted, KdbxService.buildCredentials(masterPassword)),
        throwsA(isA<KdbxUnsafeHeaderException>()),
      );
    });
  });
}
