import 'dart:typed_data';

import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:subrosa_app/config/constantes.dart';

/// Thrown before any key derivation when the header of a file asks for more memory or
/// time than the application allows: such a file would freeze or crash the device.
class KdbxUnsafeHeaderException implements KdbxException {
  const KdbxUnsafeHeaderException(this.message);

  final String message;

  @override
  String toString() => 'KdbxUnsafeHeaderException($message)';
}

/// Checks the key derivation parameters announced by a file against the limits of the
/// application, so that a crafted file (for example from a compromised server) cannot
/// make the device derive a key with gigabytes of memory or billions of rounds.
class KdbxHeaderLimits {
  KdbxHeaderLimits._();

  static const int _maxMemoryBytes = Constantes.maxKdfMemoryMebibytes * 1024 * 1024;

  /// Throws [KdbxUnsafeHeaderException] when the parameters exceed the limits.
  /// A header that cannot be read is left to the full reader, which reports the problem.
  static void check(Uint8List bytes) {
    final KdbxHeader header;
    try {
      header = KdbxHeader.read(ReaderHelper(bytes));
    } on Object {
      return;
    }

    if (header.version.major < KdbxVersion.V4.major) {
      _checkAesRounds(header.v3KdfTransformRounds);
      return;
    }

    _checkKdbx4Parameters(header);
  }

  static void _checkKdbx4Parameters(KdbxHeader header) {
    final VarDictionary parameters;
    final KdfType kdfType;
    try {
      parameters = header.readKdfParameters;
      kdfType = KeyEncrypterKdf.kdfTypeFor(parameters);
    } on Object {
      return;
    }

    if (kdfType == KdfType.Aes) {
      _checkAesRounds(KdfField.rounds.read(parameters) ?? 0);
      return;
    }

    _checkArgon2(parameters);
  }

  static void _checkAesRounds(int rounds) {
    if (rounds > Constantes.maxAesKdfRounds) {
      throw KdbxUnsafeHeaderException(
        'AES-KDF rounds $rounds exceed the limit ${Constantes.maxAesKdfRounds}',
      );
    }
  }

  static void _checkArgon2(VarDictionary parameters) {
    final memoryBytes = KdfField.memory.read(parameters) ?? 0;
    final iterations = KdfField.iterations.read(parameters) ?? 0;
    final parallelism = KdfField.parallelism.read(parameters) ?? 0;

    if (memoryBytes > _maxMemoryBytes) {
      throw KdbxUnsafeHeaderException(
        'Argon2 memory $memoryBytes bytes exceeds the limit $_maxMemoryBytes',
      );
    }
    if (iterations > Constantes.maxKdfIterations) {
      throw KdbxUnsafeHeaderException(
        'Argon2 iterations $iterations exceed the limit ${Constantes.maxKdfIterations}',
      );
    }
    if (parallelism > Constantes.maxKdfParallelism) {
      throw KdbxUnsafeHeaderException(
        'Argon2 parallelism $parallelism exceeds the limit ${Constantes.maxKdfParallelism}',
      );
    }
  }
}
