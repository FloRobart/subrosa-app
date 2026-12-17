import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/utils/argon2_cost_limit.dart';

void main() {
  const kibibyte = 1024;
  const mebibyte = 1024 * kibibyte;

  group('maxArgon2IterationsFor', () {
    test('allows 100 iterations with 512 MiB', () {
      expect(maxArgon2IterationsForMebibytes(512), 100);
    });

    test('still accepts the largest memory, with fewer iterations', () {
      expect(
        maxArgon2IterationsForMebibytes(Constantes.maxKdfMemoryMebibytes),
        50,
      );
    });

    /* A database written by KeePassDX: 64 MiB and 125 iterations */
    test('allows more iterations with less memory', () {
      expect(maxArgon2IterationsForMebibytes(64), 800);
      expect(maxArgon2IterationsForMebibytes(64), greaterThanOrEqualTo(125));
    });

    test('allows the default settings of new vaults', () {
      expect(
        maxArgon2IterationsForMebibytes(Constantes.defaultKdfMemoryMebibytes),
        greaterThanOrEqualTo(Constantes.defaultKdfIterations),
      );
    });

    test('gives the same limit for a memory in bytes or in mebibytes', () {
      expect(
        maxArgon2IterationsFor(memoryBytes: 64 * mebibyte),
        maxArgon2IterationsForMebibytes(64),
      );
    });

    test(
      'rounds down for a memory which is not a whole number of mebibytes',
      () {
        /* 512 MiB × 100 iterations / 1.5 MiB = 34133.33 iterations */
        expect(maxArgon2IterationsFor(memoryBytes: 1536 * kibibyte), 34133);
      },
    );
  });
}
