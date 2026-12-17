import 'dart:typed_data';

import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/utils/argon2_cost_limit.dart';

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
/// The Argon2 iterations are limited together with the memory, by the cost of the
/// derivation: a file with little memory may use many iterations.
///
/// The lower bounds matter as much as the upper ones: a UInt64 above 2^63 reads as a
/// negative Dart integer, and the native Argon2 library receives the parameters as
/// 32-bit unsigned integers, which turns a negative value into an enormous one.
class KdbxHeaderLimits {
  KdbxHeaderLimits._();

  static const int _maxMemoryBytes =
      Constantes.maxKdfMemoryMebibytes * 1024 * 1024;

  /// The smallest memory Argon2 accepts: 8 KiB.
  static const int _minMemoryBytes = 8 * 1024;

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
    _requireWithin('AES-KDF rounds', rounds, 0, Constantes.maxAesKdfRounds);
  }

  static void _checkArgon2(VarDictionary parameters) {
    final memoryBytes = KdfField.memory.read(parameters) ?? 0;
    final iterations = KdfField.iterations.read(parameters) ?? 0;
    final parallelism = KdfField.parallelism.read(parameters) ?? 0;

    _requireWithin(
      'Argon2 memory (bytes)',
      memoryBytes,
      _minMemoryBytes,
      _maxMemoryBytes,
    );

    /* Checked after the memory, which is now known to be positive: the limit of the
       iterations depends on it (see Constantes.maxKdfCostMebibyteIterations) */
    _requireWithin(
      'Argon2 iterations with $memoryBytes bytes of memory',
      iterations,
      1,
      maxArgon2IterationsFor(memoryBytes: memoryBytes),
    );
    _requireWithin(
      'Argon2 parallelism',
      parallelism,
      1,
      Constantes.maxKdfParallelism,
    );
  }

  /// Throws [KdbxUnsafeHeaderException] when [value] is outside [minimum]..[maximum].
  static void _requireWithin(
    String parameterName,
    int value,
    int minimum,
    int maximum,
  ) {
    if (value >= minimum && value <= maximum) {
      return;
    }

    throw KdbxUnsafeHeaderException(
      '$parameterName $value is outside the limits $minimum..$maximum',
    );
  }
}
